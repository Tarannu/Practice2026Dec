public with sharing class AccountHadler {
    public AccountHadler() {

    }

    public static void handleAccountContacts(List<Account> newAccounts, Map<Id, Account> oldMap) {
        
        
        Map<Id, String> accPhoneMap = new Map<Id, String>();
        
        for(Account acc : newAccounts){
            if(oldMap != null && acc.Phone != oldMap.get(acc.Id).Phone){
                accPhoneMap.put(acc.Id, acc.Phone);

            }
        }
        if(accPhoneMap.isEmpty()) return;

        List<Contact> contactsToUpdate = new List<Contact>();
        for(Contact con : [SELECT Id, Phone, AccountId FROM Contact WHERE AccountId IN :accPhoneMap.keySet()]){
               
            if(accPhoneMap.containsKey(con.AccountId)){
                con.Phone = accPhoneMap.get(con.AccountId);
                contactsToUpdate.add(con);
            }
        }

        if(!contactsToUpdate.isEmpty()){
            update contactsToUpdate;
        }
    }
}