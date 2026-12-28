public with sharing class CaseHandler {
    public CaseHandler() {

    }

    Public static void handleAccountOpenCases(List<Case> newCases, Map<Id, Case> oldMap) {
        Set<Id> accIds = new Set<Id>();
        //delete
        if (newCases == null) {
            for(Case c : oldMap.values()){
                if(c.AccoundId !=null){
                    accIds.add(c.AccounId);
                }
            }else {
                for(case c: newCases){
                    if(c.AccountId !=null)

                        accIds.add(c.AccoundId);
                }
            }

            if(accIds.isEmpty()) return;

            Map <Id, Integer>  accMap = new Map<Id,Integer>();

            for(AggregaedResults ar : [ Select AccountId, Count(Id) cnt from Case where AccountId In :accIds and Status != ‘Closed’ GROUP BY AccountId]){

                if(ar.AccountId != null) {
                    accMap.put((Id) ar.Get(AccountId), (Integer) ar.Get(cnt));
                }


            }

            List<Account> accsToUpdate = new List<Account>();

            for(Id a:Accids){

                Account acc =  new Account();

                if(accMap.containsKey(a)){

                    acc.Id = a;
                    acc.Number_of_Open_cases = accMap.get(a.Id);

                }else{
                    acc.Id = a;
                    acc.Number_of_Open_cases = 0;

                }
                accsToUpdate.add(acc);




            }
            if(!accsToUpdate.isEmpty()){
                Update accsToUpdate;
            }


        }

    }
}