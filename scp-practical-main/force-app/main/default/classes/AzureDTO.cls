public class AzureDto {
  public class AzureEvent {
    @InvocableVariable(required=true)
    public String type;
    
    @InvocableVariable
    public String sobjectName;
    
    @InvocableVariable
    public String targetSystem;
    
    @InvocableVariable
    public String payloadJson;
    
    @InvocableVariable
    public List<String> trackFields;
    
    public Datetime createdAt;
    public String createdById;
    
    public AzureEvent() {
      // default constructor
    }
    
    public AzureEvent(String type, String payloadJson) {
      this.type = type;
      this.payloadJson = payloadJson;
    }
  }
  
  public class CoreLogicForeclosureInfo {
    @InvocableVariable(required=true)
    public String v1PropertyId;
    
    @InvocableVariable
    public String siteInfoId;
    
    public String foreclosureStage;
  }
  
  public class DeedRetrievalInfo {
    @AuraEnabled
    public String fipsCode;
    
    @AuraEnabled
    public String saleDocumentNumber;
    
    @AuraEnabled
    public String saleRecordingDate;
    
    @AuraEnabled
    public String opportunityId;
    
    public String status;
    public String fileUrl;
    public Boolean success;
    public String message;
  }
  
  public class LeadScore {
    @InvocableVariable
    public String leadId;
    
    @InvocableVariable 
    public String Email;

    @InvocableVariable 
    public String FirstName;

    @InvocableVariable 
    public String LastName;

    @InvocableVariable 
    public String Street;

    @InvocableVariable 
    public String City;

    @InvocableVariable 
    public String State;

    @InvocableVariable 
    public String PostalCode;

    @InvocableVariable 
    public String Phone;
  }
  
}