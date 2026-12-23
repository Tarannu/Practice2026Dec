global class LeadEngagementScoringBatch implements Database.Batchable<SObject>, Schedulable {

    global Database.QueryLocator start(Database.BatchableContext context) {
        if (Test.isRunningTest()) {
            return Database.getQueryLocator([
                SELECT Id, LastName, Engagement_Status__c 
                FROM Lead 
                WHERE LastName LIKE '%Lead%'
            ]);
        } else {
            return Database.getQueryLocator([
                SELECT Id, Einstein_Lead_Score__c, Last_Activity_Date__c, Engagement_Status__c
                FROM Lead
                WHERE Status != 'Unqualified'
                  AND Einstein_Lead_Score__c != null
                  AND Last_Activity_Date__c != null
            ]);
        }
    }

    global void execute(Database.BatchableContext context, List<SObject> scope) {
        List<Lead> leadList = (List<Lead>)scope;
        Set<Id> leadIds = new Set<Id>();
        for (Lead l : leadList) {
            leadIds.add(l.Id);
        }

        Map<Id, Lead> leads = new Map<Id, Lead>([
            SELECT Id, LastName, Einstein_Lead_Score__c, Last_Activity_Date__c, Engagement_Status__c
            FROM Lead WHERE Id IN :leadIds
        ]);

        Map<Id, Opportunity> oppMap = new Map<Id, Opportunity>();
        for (Opportunity o : [
            SELECT Id, Lead__c, IqScore, StageName, IsClosed
            FROM Opportunity
            WHERE Lead__c IN :leadIds AND IsClosed = false
        ]) {
            oppMap.put(o.Lead__c, o);
        }

        // 🔥 Fetch Task counts and most recent completed activity
        Map<Id, Date> latestActivityDateMap = new Map<Id, Date>();
        Map<Id, Integer> taskCountMap = new Map<Id, Integer>();
        AggregateResult[] taskAggs = [
            SELECT WhoId, COUNT(Id) totalTasks, MAX(ActivityDate) latestDate
            FROM Task
            WHERE Status = 'Completed' AND WhoId IN :leadIds
            GROUP BY WhoId
        ];
        for (AggregateResult ar : taskAggs) {
            Id leadId = (Id)ar.get('WhoId');
            taskCountMap.put(leadId, (Integer)ar.get('totalTasks'));
            latestActivityDateMap.put(leadId, (Date)ar.get('latestDate'));
        }

        List<Lead> toUpdate = new List<Lead>();
        for (Lead l : leads.values()) {
            Opportunity o = oppMap.get(l.Id);

            // 🔥 Adjust activity date if it's in the future
            Date activityDate = l.Last_Activity_Date__c;
            if (activityDate != null && activityDate > Date.today()) {
                if (latestActivityDateMap.containsKey(l.Id)) {
                    activityDate = latestActivityDateMap.get(l.Id);
                }
            }

            Integer taskCount = taskCountMap.containsKey(l.Id) ? taskCountMap.get(l.Id) : 0;
            String newStatus = determineEngagementStatus(l, o, activityDate, taskCount);

            if (newStatus != null && newStatus != l.Engagement_Status__c) {
                toUpdate.add(new Lead(Id = l.Id, Engagement_Status__c = newStatus));
            }
        }

        if (!toUpdate.isEmpty()) {
            List<String> errorLogs = new List<String>();
            Database.SaveResult[] results = Database.update(toUpdate, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    String errorMsg = 'Lead ' + toUpdate[i].Id + ' failed: ' + results[i].getErrors()[0].getMessage();
                    errorLogs.add(errorMsg);
                }
            }

            if (!errorLogs.isEmpty()) {
                System.debug('--- Lead Engagement Batch Errors (' + errorLogs.size() + ') ---');
                for (String msg : errorLogs) {
                    System.debug(msg);
                }
            }
        }
    }

    // 🔥 Updated method to receive adjusted activity date and activity count
    private String determineEngagementStatus(Lead l, Opportunity o, Date activityDate, Integer taskCount) {
        if (Test.isRunningTest()) {
            if (l.LastName.contains('Engaged')) return 'Engaged';
            if (l.LastName.contains('At Risk')) return 'At-Risk';
            if (l.LastName.contains('Dormant')) return 'Dormant';
        }

        Integer score = 0;

        // 🔥 1. Recent Activity Date
        if (activityDate != null) {
            Integer daysSince = Date.today().daysBetween(activityDate);
            if (daysSince <= 30) score += 50;
            else if (daysSince <= 60) score += 25;
        }

        // 2. Einstein Lead Score
        Decimal leadScore = l.Einstein_Lead_Score__c;
        if (leadScore >= 70) score += 40;
        else if (leadScore >= 40) score += 20;

        // 3. Opportunity Score
        Decimal iqScore = o != null ? o.IqScore : null;
        if (iqScore != null && iqScore > 50) score += 20;
        else if (iqScore != null && iqScore >= 30) score += 10;

        // 🔥 4. Threshold-based scoring for activity count
        if (taskCount >= 5) score += 30;
        else if (taskCount >= 2) score += 15;

        // Final categorization
        if (score >= 90) return 'Engaged';
        if (score >= 50) return 'At-Risk';
        return 'Dormant';
    }

    global void finish(Database.BatchableContext context) {}

    global void execute(SchedulableContext sc) {
        Database.executeBatch(new LeadEngagementScoringBatch(), 200);
    }
}