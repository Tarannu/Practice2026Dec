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
           }

           
           List<Account> accountsToUpdate = new List<Account>();
           List<AggregateResult> aggregateResults = [SELECT Id,AccountId,COUNT(ID) total_cons
                                                    FROM Contacts
                                                    WHERE Id IN :accountIds Group By AccountId];

           for(AggregateResult ar : aggregateResults){
               Account acc = new Account(Id = (Id) ar.get('AccountId'), Number_of_Contacts__c = (Integer)ar.get('total_cons'));
               accountsToUpdate.add(acc);
           }
           if(!accountsToUpdate.isEmpty()){
               update accountsToUpdate;
           }

    }
    
