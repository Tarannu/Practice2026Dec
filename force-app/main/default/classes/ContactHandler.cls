public without sharing class ContactHandler {
    public ContactHandler() {
    }

    public static void handleAccount(List<Contact> newContacts, Map<Id, Contact> oldMap) {

        Set<Id> accountIds = new Set<Id>();
        if(newContacts == null){ //delete
            for(contact oldCon : oldMap.values()){
                if(oldCon.AccountId != null){
                    accountIds.add(oldCon.AccountId);
                }
            }
        } else{
            for(contact con : newContacts){

                if(oldMap == null){ //insert
                    accountIds.add(con.AccountId); //insert or update
                }else if(con.AccountId != oldMap.get(con.Id).AccountId){ // moved to another account
                    accountIds.add(con.AccountId);
                    accountIds.add(oldMap.get(con.Id).AccountId);
                }
            }
        }

        List<Account> accountsToUpdate = new List<Account>();
        List<AggregateResult> aggregateResults = [SELECT AccountId,COUNT(ID) total_cons
            FROM Contact
            WHERE AccountId IN :accountIds Group By AccountId];
        Map<Id,Integer> accMap = new Map<Id,Integer>();
        for(AggregateResult ar : aggregateResults){

            accMap.put((Id) ar.get('AccountId'), (Integer) ar.get('total_cons'));

        }

        for(Id accId : accountIds){
            if(accId == null){
                continue;
            }
            Account a = new Account();
            a.Id = accId;
            a.Number_of_Contacts__c = accMap.containsKey(accId) ? accMap.get(accId) : 0;
            accountsToUpdate.add(a);
        }
        if(!accountsToUpdate.isEmpty()){
            update accountsToUpdate;
        }

    }

    public static void handleContactEmail(List<Contact> newContacts) {

        List<String> emailList = new List<String>();
        Set<Id> conIds = new Set<Id>();

        for(Contact con : newContacts){
            if(con.Email != null){
                emailList.add(con.Email.toLowerCase());
            }
            if(con.Id != null){
                conIds.add(con.Id);
            }
        }

        List<Contact> contactsWithSameEmail =
            [SELECT Id, Email
            FROM Contact
            WHERE Email IN :emailList AND Id NOT IN :conIds];
        Set<String> existingEmailList = new Set<String>();
        for(contact c:contactsWithSameEmail){
            existingEmailList.add(c.Email.toLowerCase());
        }
        for(Contact con : newContacts){

            if(con.email != null && existingEmailList.contains(con.Email.toLowerCase())){
                con.Email.addError('A Contact with this email already exists.');
            }

        }

    }

}

