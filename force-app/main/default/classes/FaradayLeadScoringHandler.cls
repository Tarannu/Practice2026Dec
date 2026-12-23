public class FaradayLeadScoringHandler extends AsyncJobHandler {
    
    @InvocableMethod(label='Process Azure Lead Score')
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
    
    public override Object handle(AsyncJobDto.HandleReq req) {
        List<AzureDto.LeadScore> leadInfoList = new List<AzureDto.LeadScore>();
        
        for (Async_Job__c job : req.jobs) {
            List<AzureDto.LeadScore> jobLeads =
                (List<AzureDto.LeadScore>) JSON.deserialize(job.Request__c, List<AzureDto.LeadScore>.class);
            leadInfoList.addAll(jobLeads);
        }
        
        if (!leadInfoList.isEmpty()) {
            processLeadScoring(leadInfoList);
        }
        
        return 'Azure Lead Scoring Job Successfully Completed';
    }
    
    private void processLeadScoring(List<AzureDto.LeadScore> leadInfoList) {
        
        List<Lead> leadsToUpdate = new List<Lead>();
        
        for (AzureDto.LeadScore leadInfo : leadInfoList) {
            try {
                Map<String, Object> responseMap = AzureService.OBJ.processLeadScore(leadInfo);
                
                Lead leadToUpdate = new Lead(Id = leadInfo.leadId);
                leadToUpdate.fdy_dc816fc7_propensity_probability__c = (Decimal) responseMap.get('propensity_probability');
                leadToUpdate.fdy_dc816fc7_propensity_percentile__c = (Decimal) responseMap.get('propensity_percentile');
                
                leadsToUpdate.add(leadToUpdate);
                
            } catch (Exception e) {
                String details = 'Lead ID: ' + leadInfo.leadId + '\nException: ' + e.getMessage() + '\nStackTrace: ' + ut.getStackTrace(e);
                details += '\nLead info: ' + JSON.serialize(leadInfo);
                AppLogger.create('Error', 'Azure Faraday Score', 'Process Lead', 'Failed to process lead score', details);
            }
        }
        
        if (!leadsToUpdate.isEmpty()) {
            
            update leadsToUpdate;
             String details = 'Lead ID: ' + leadInfoList[0].leadId;
             details += '\nLead info: ' + JSON.serialize(leadInfoList[0]);
             AppLogger.create('Debug', 'Azure Faraday Score', 'Process Lead', 'Successfully processed lead score', details);
        }
        
    }
}
