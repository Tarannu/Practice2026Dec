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

    }

    public statc  void handleDelete(Map<Id, Opportunity> oldMap) {

        if(oldMap == null) {
            return;
        }
        for(Opportunity opp : oldMap.values()) {
            if(opp.StageName == 'Closed Won') {
                opp.addError('Cannot delete a Closed Won opportunity.');
            }
        }
    }

    public static void handleOpportunityRevenueRollup(List<Opportunity> newOpps, Map<Id, Opportunity> oldMap) {

        Set<Id> accountIds = new Set<Id>();
        //Total_Closed_Won_Revenue__c on Account — the sum of Amount for all Closed Won
        //delete
        if(oldMap != null) {
            for(Opportunity opp : oldMap.values()) {
                if(opp.StageName == 'Closed Won') {
                    accountIds.add(opp.AccountId);
                }
            }
        }
        if(newOpps != null) {
            for(Opportunity opp : newOpps) {
                if(!accountIds.contains(opp.AccountId)) {
                    accountIds.add(opp.AccountId);
                }
            }
        }

        accountIds.remove(null);
        Map<Id, Decimal> accountRevenueMap = new Map<Id, Decimal>();

        for(AggregateResult ar : [SELECT AccountId, SUM(Amount) totalRevenue FROM Opportunity WHERE StageName = 'Closed Won' AND AccountId IN :accountIds GROUP BY AccountId]){
            Id accountId = (Id)ar.get('AccountId');
            Decimal totalRevenue = (Decimal)ar.get('totalRevenue');

            accountRevenueMap.put(accountId, totalRevenue);
        }

        Map<Id,Decimal> currentAccountRevenueMap = new Map<Id, Decimal>();
        for(Account acc : [SELECT Id, Total_Closed_Won_Revenue__c FROM Account WHERE Id IN :accountIds]){
            currentAccountRevenueMap.put(acc.Id, acc.Total_Closed_Won_Revenue__c);
        }

        List<Account> accountsToUpdate = new List<Account>();
        for(Id accountId : accountIds){

            if(currentAccountRevenueMap.containsKey(accountId) && accountRevenueMap.containsKey(accountId) && currentAccountRevenueMap.get(accountId) == accountRevenueMap.get(accountId)){
                continue;
            }

            Account acc = new Account(Id = accountId);
            acc.Total_Closed_Won_Revenue__c = accountRevenueMap.containsKey(accountId) ? accountRevenueMap.get(accountId) : 0;
            accountsToUpdate.add(acc);

        }

        if(!accountsToUpdate.isEmpty()){
            update accountsToUpdate;
        }
    }

    public static void handleOpportunityUndelete(List<Opportunity> newOpps) {
        List<Opportunity> oppsToUpdate = new List<Opportunity>();
        for (Opportunity o: newOpps){
            if(o.stageName == "Closed Won" || o.stageName =="Closed Lost")
            { 
                Opportunity opp = new Opportunity(Id = o.Id);
                opp.StageName = 'Prospecting';
                opp.CloseDate = Date.today().addDays(30);
                oppsToUpdate .add(opp);
            }

        }

        If(!oppToUpdate.isEmpty()){
                Update oppsToUpdate;

            }
    }