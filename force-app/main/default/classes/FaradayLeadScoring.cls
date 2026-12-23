public class FaradayLeadScoring {
    @InvocableMethod
    public static void processLead(List<AzureDto.LeadScore> leadInfoList) {
        if (leadInfoList == null || leadInfoList.isEmpty()) {
            throw new ValException('No LeadScore records were provided.');
        }

        Integer existingJobs = [SELECT COUNT() FROM Async_Job__c 
                                WHERE Module__c = 'Faraday' 
                                AND Action__c = 'LeadScoring' 
                                AND Status__c IN ('Pending', 'Processing')];

        if (existingJobs > 0) {
            return;
        }

        AsyncJobDto.NewJobReq jobReq = new AsyncJobDto.NewJobReq( 
            'Faraday', 
            'LeadScoring', 
            null,
            leadInfoList
        );

        Sf.asyncJob.startJob(jobReq);
    }
}