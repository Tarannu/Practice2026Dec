
global class LeadEngagementScoringBatch
    implements Database.Batchable<SObject>, Schedulable {

    // --------------------------------------------------
    // 1. START: Retrieve Leads for scoring
    // --------------------------------------------------
    global Database.QueryLocator start(Database.BatchableContext context) {

        return Database.getQueryLocator([
            SELECT Id
            FROM Lead
            WHERE Status != 'Unqualified'
        ]);
    }

    // --------------------------------------------------
    // 2. EXECUTE: Process Leads in bulk
    // --------------------------------------------------
    global void execute(
        Database.BatchableContext context,
        List<SObject> scope
    ) {
        Date today = Date.today();

        Set<Id> leadIds = new Set<Id>();

        for (SObject record : scope) {
            leadIds.add(record.Id);
        }

        if (leadIds.isEmpty()) {
            return;
        }

        // Retrieve Lead scoring information
        Map<Id, Lead> leads = new Map<Id, Lead>([
            SELECT Id,
                   LastName,
                   Einstein_Lead_Score__c,
                   LastActivityDate,
                   Engagement_Status__c
            FROM Lead
            WHERE Id IN :leadIds
        ]);

        // --------------------------------------------------
        // 3. Retrieve highest Opportunity score per Lead
        // --------------------------------------------------
        Map<Id, Decimal> opportunityScoreMap =
            new Map<Id, Decimal>();

        for (Opportunity opp : [
            SELECT Id, Lead__c, IqScore
            FROM Opportunity
            WHERE Lead__c IN :leadIds
              AND IsClosed = false
        ]) {
            if (opp.IqScore == null) {
                continue;
            }

            if (
                !opportunityScoreMap.containsKey(opp.Lead__c) ||
                opp.IqScore > opportunityScoreMap.get(opp.Lead__c)
            ) {
                opportunityScoreMap.put(
                    opp.Lead__c,
                    opp.IqScore
                );
            }
        }

        // --------------------------------------------------
        // 4. Count ALL completed Tasks per Lead
        // --------------------------------------------------
        Map<Id, Integer> taskCountMap =
            new Map<Id, Integer>();

        AggregateResult[] taskCounts = [
            SELECT WhoId, COUNT(Id) totalTasks
            FROM Task
            WHERE Status = 'Completed'
              AND WhoId IN :leadIds
            GROUP BY WhoId
        ];

        for (AggregateResult result : taskCounts) {
            Id leadId = (Id) result.get('WhoId');

            taskCountMap.put(
                leadId,
                (Integer) result.get('totalTasks')
            );
        }

        // --------------------------------------------------
        // 5. Find latest completed Task date that is not future
        // --------------------------------------------------
        Map<Id, Date> latestActivityDateMap =
            new Map<Id, Date>();

        AggregateResult[] latestActivities = [
            SELECT WhoId, MAX(ActivityDate) latestDate
            FROM Task
            WHERE Status = 'Completed'
              AND WhoId IN :leadIds
              AND ActivityDate <= :today
            GROUP BY WhoId
        ];

        for (AggregateResult result : latestActivities) {
            Id leadId = (Id) result.get('WhoId');

            latestActivityDateMap.put(
                leadId,
                (Date) result.get('latestDate')
            );
        }

        // --------------------------------------------------
        // 6. Calculate engagement status
        // --------------------------------------------------
        List<Lead> leadsToUpdate = new List<Lead>();

        for (Lead leadRecord : leads.values()) {

            Decimal opportunityScore =
                opportunityScoreMap.get(leadRecord.Id);

            Integer completedTaskCount =
                taskCountMap.containsKey(leadRecord.Id)
                ? taskCountMap.get(leadRecord.Id)
                : 0;

            // Use Salesforce standard LastActivityDate
            Date activityDate = leadRecord.LastActivityDate;

            // Fall back to latest completed Task when
            // LastActivityDate is missing or future-dated.
            if (
                activityDate == null ||
                activityDate > today
            ) {
                if (
                    latestActivityDateMap.containsKey(
                        leadRecord.Id
                    )
                ) {
                    activityDate =
                        latestActivityDateMap.get(
                            leadRecord.Id
                        );
                }
            }

            String newStatus = determineEngagementStatus(
                leadRecord.Einstein_Lead_Score__c,
                opportunityScore,
                activityDate,
                completedTaskCount,
                today
            );

            // Sparse update: only update Engagement Status
            if (
                newStatus != null &&
                newStatus != leadRecord.Engagement_Status__c
            ) {
                leadsToUpdate.add(
                    new Lead(
                        Id = leadRecord.Id,
                        Engagement_Status__c = newStatus
                    )
                );
            }
        }

        // --------------------------------------------------
        // 7. Partial DML update and error handling
        // --------------------------------------------------
        if (!leadsToUpdate.isEmpty()) {

            Database.SaveResult[] results =
                Database.update(leadsToUpdate, false);

            for (Integer i = 0; i < results.size(); i++) {

                if (!results[i].isSuccess()) {

                    for (
                        Database.Error err :
                        results[i].getErrors()
                    ) {
                        System.debug(
                            LoggingLevel.ERROR,
                            'Lead update failed. Lead Id: ' +
                            leadsToUpdate[i].Id +
                            ' | Error: ' +
                            err.getMessage()
                        );
                    }
                }
            }
        }
    }

    // --------------------------------------------------
    // 8. ENGAGEMENT SCORING LOGIC
    // --------------------------------------------------
    @TestVisible
    private static String determineEngagementStatus(
        Decimal leadScore,
        Decimal opportunityScore,
        Date activityDate,
        Integer taskCount,
        Date today
    ) {

        Integer score = 0;
        Integer daysSinceActivity = null;

        Boolean isRecentActivity = false;

        // 1. Activity recency
        // Future dates cannot receive recency points.
        if (
            activityDate != null &&
            activityDate <= today
        ) {
            daysSinceActivity =
                activityDate.daysBetween(today);

            if (daysSinceActivity <= 30) {
                score += 50;
            }
            else if (daysSinceActivity <= 60) {
                score += 25;
            }

            // Mandatory condition for Engaged status
            if (daysSinceActivity <= 60) {
                isRecentActivity = true;
            }
        }

        // 2. Einstein Lead Score
        if (leadScore != null) {

            if (leadScore >= 70) {
                score += 40;
            }
            else if (leadScore >= 40) {
                score += 20;
            }
        }

        // 3. Open Opportunity IQ Score
        // No Opportunity means no additional points,
        // not a penalty.
        if (opportunityScore != null) {

            if (opportunityScore > 50) {
                score += 20;
            }
            else if (opportunityScore >= 30) {
                score += 10;
            }
        }

        // 4. Completed Task count
        // Count is independent of Task activity date.
        if (taskCount != null) {

            if (taskCount >= 5) {
                score += 30;
            }
            else if (taskCount >= 2) {
                score += 15;
            }
        }

        // 5. Final classification
        if (score >= 90 && isRecentActivity) {
            return 'Engaged';
        }

        if (score >= 50) {
            return 'At-Risk';
        }

        return 'Dormant';
    }

    // --------------------------------------------------
    // 9. FINISH
    // --------------------------------------------------
    global void finish(Database.BatchableContext context) {
        System.debug(
            'Lead Engagement Scoring Batch completed.'
        );
    }

    // --------------------------------------------------
    // 10. SCHEDULABLE EXECUTION
    // --------------------------------------------------
    global void execute(SchedulableContext sc) {

        Database.executeBatch(
            new LeadEngagementScoringBatch(),
            200
        );
    }
}
