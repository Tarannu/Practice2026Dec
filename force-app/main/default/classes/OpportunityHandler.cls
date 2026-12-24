public with sharing class OpportunityHandler {
    public OpportunityHandler() {

    }

    //Write a before update trigger on Opportunity that automatically sets CloseDate to today when the StageName changes to "Closed Won".
    public static void handleOpportunity(List<Opportunity> newOpps, Map<Id, Opportunity> oldMap) {
        if(newOpps == null || oldMap == null) {
            return;
        }
        List<Opportunity> oppsToUpdate = new List<Opportunity>();
        for(Opportunity opp : newOpps) {
            Opportunity oldOpp = oldMap.get(opp.Id);
            if(oldOpp.StageName != opp.StageName && opp.StageName == 'Closed Won') {
                opp.CloseDate = Date.today();
                oppsToUpdate.add(opp);
            }
        }
        if(!oppsToUpdate.isEmpty()) {
            update oppsToUpdate;
        }
    }

}