trigger ContactTrigger on Contact (before insert, after insert, after update, after delete, after undelete) {

    if(trigger.isAfter){
        ContactHandler.handleAccount(trigger.new, trigger.oldMap);
    }

    if(trigger.isBefore && (trigger.isInsert || trigger.isUpdate)){
        ContactHandler.handleContactEmail(trigger.new);
    }

}