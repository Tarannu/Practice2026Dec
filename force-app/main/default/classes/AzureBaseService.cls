public with sharing class AzureBaseService {
    public AzureBaseService() {

    }

}

//“When a lead is created, we send it to an outside scoring API and save the score. Here's the code.”

trigger LeadTrigger on Lead (before insert,after insert) {

If(Trigger.isBefore && Trigger.isInsert) {
    If(Trigger.new.size()>0){
        LeadScoringService leadScoringService = new LeadScoringService(Trigger.new);
        System.enqueueJob(leadScoringService);
    }   
}
}
//Controller behind a partner portal search
//“Partner portal users search members by last name. Here's the Apex behind the component.”

public class MemberController {
    @AuraEnabled
    public static List<Contact> getMembers(String lastName) {
        String q = 'SELECT Id, Name, Birthdate, SSN__c FROM Contact '
                 + 'WHERE LastName = \'' + lastName + '\''
                 +'With USER_MODE'
                 ;
        return Database.query(q);
    }
}