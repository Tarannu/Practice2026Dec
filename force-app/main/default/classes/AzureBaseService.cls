public with sharing class AzureBaseService {
    public AzureBaseService() {

    }

}

“Sales keeps closing deals as Won with a zero amount. A developer wrote this. Is it right?”

trigger OpportunityTrigger on Opportunity (before update,before insert) {
    if(Trigger.isBefore && (Trigger.isInsert || Trigger.isUpdate)) {
       
            for (Opportunity opp : Trigger.new) {
                
                Opportunity oldOpp = Trigger.oldMap.get(opp.Id);
                if (oldOpp != null && oldOpp.StageName == 'Closed Won' && opp.StageName == 'Closed Won' && (opp.Amount == null || opp.Amount <= 0)) {
                    opp.addError('Amount required');
                }else if (oldOpp == null && opp.StageName == 'Closed Won' && (opp.Amount == null || opp.Amount <= 0)) {
                    opp.addError('Amount required');
                }
            
        }
    }
    
}