trigger ContactTrigger on Contact (before insert, after insert, after update, after delete, after undelete) {

    if(trigger.isAfter){
        ContactHandler.handleAccount(trigger.new, trigger.oldMap);
    }

}