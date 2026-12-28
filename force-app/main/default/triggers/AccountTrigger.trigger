trigger AccountTrigger on Account (before insert, before delete, after insert, after update, after delete, after undelete) {

    //Write an after update trigger on Account that propagates the Account's Phone to all child Contacts' Phone field whenever the Account's Phone changes.
    if(trigger.isAfter && trigger.isUpdate){
        if(TriggerHandler.hasRun.contains('AccountTrigger')) return;
        TriggerHandler.hasRun.add('AccountTrigger');
        AccountHadler.handleAccountContacts(trigger.new, trigger.oldMap);
    }


}