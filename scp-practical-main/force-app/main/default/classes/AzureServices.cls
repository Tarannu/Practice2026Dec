public class AzureService extends AzureBaseService {

  public static final AzureService OBJ = new AzureService();
  
  private AzureService() {
    // Private constructor
  }
  
    public void publishEvents(List<AzureDto.AzureEvent> events) {
    Map<String,Object> responseMap = sendEventToAzure(events);
    
    Map<String, Object> body = (Map<String, Object>)responseMap.get('body');
    HttpDto.HttpResp httpResp = (HttpDto.HttpResp)responseMap.get('httpResp');
    
    if (Sf.settings.getBoolean('AzureEventsCreateSuccessLog', true)) {
      String details = 'Request\n====\n' + JSON.serialize(body) + '\n\nResponse\n====\n' + JSON.serialize(httpResp);
      AppLogger.create('Debug', 'Azure', 'publishAzureEvents', 'Successfully published to Azure', details);
    }
    }

    public AzureDto.CoreLogicForeclosureInfo getCoreLogicForeclosureInfo(String propertyId) {
    HttpDto.HttpReq httpReq = new HttpDto.HttpReq();
    httpReq.method = 'POST';
    httpReq.body = Ut.mapOf('propertyId', propertyId);
    
    HttpDto.HttpResp resp = invokeHttpFunction(
      Sf.settings.getString('AzureCoreLogicApp'),
    Sf.settings.getString('AzureSfdcEventsFunction', 'ForeClosure'),
    httpReq
      );
    
    Map<String, Object> respJson = (Map<String, Object>) Json.deserializeUntyped(resp.body);
    String foreclosureString = (String) respJson.get('foreclosure');
    
    if(resp.statusCode == 200 ){
      String details = 'Request\n====\n' + JSON.serialize(respJson) + '\n\nResponse\n====\n' + JSON.serialize(resp);
      AppLogger.create('Debug', 'Foreclosure', 'Get Foreclosure', 'Successfully published events to Azure', details);
    }
    
    return (AzureDto.CoreLogicForeclosureInfo) Json.deserialize(foreclosureString, AzureDto.CoreLogicForeclosureInfo.class);
  }
  
  public AzureDto.DeedRetrievalInfo retrieveDeedDocument(AzureDto.DeedRetrievalInfo deedInfo) {
    Map<String, Object> payload = new Map<String, Object>{
      'fipsCode' => deedInfo.fipsCode,
      'saleDocumentNumber' => deedInfo.saleDocumentNumber,
      'saleRecordingDate' => deedInfo.saleRecordingDate,
      'opportunityId' => deedInfo.opportunityId
    };
    
    HttpDto.HttpReq httpReq = new HttpDto.HttpReq();
    httpReq.method = 'POST';
    httpReq.body = payload;
    
    HttpDto.HttpResp httpResp = invokeHttpFunction(
      Sf.settings.getString('AzureCoreLogicApp'),
    Sf.settings.getString('AzureSfdcEventsFunction', 'Deed'),
    httpReq
      );
    
    Map<String, Object> response = (Map<String, Object>) JSON.deserializeUntyped(httpResp.body);
    deedInfo.fileUrl = (String) response.get('File_Url__c');
    
    if (httpResp.statusCode == 200) {
      if((Boolean) response.get('success') == false){
        throw new ValException('Deed not found');
      }
      String details = 'Request\n====\n' + JSON.serialize(response) + '\n\nResponse\n====\n' + JSON.serialize(httpResp);
      AppLogger.create('Debug', 'Deed Button', 'Get Deed', 'Successfully published events to Azure', details);
    }
        return deedInfo;
  }
  
  public Map<String, Object> processLeadScore(AzureDto.LeadScore leadRecord) {
    Map<String, String> requestBody = new Map<String, String>{
      'Email' => leadRecord.Email,
      'FirstName' => leadRecord.FirstName,
      'LastName' => leadRecord.LastName,
      'StreetAddress' => leadRecord.Street,
      'City' => leadRecord.City,
      'State' => leadRecord.State,
      'PhoneNumber' => leadRecord.Phone,
      'PostalCode' => leadRecord.postalCode
    };
    
    HttpDto.HttpReq httpReq = new HttpDto.HttpReq();
    httpReq.method = 'POST';
    httpReq.body = requestBody;
    
    HttpDto.HttpResp resp = invokeHttpFunction(
      Sf.settings.getString('AzureFaradayApp'),
    Sf.settings.getString('AzureSfdcEventsFunction','leadscore'),
    httpReq
      );
    
    Map<String, Object> respJson = (Map<String, Object>) Json.deserializeUntyped(resp.body);
    
    if (resp.statusCode == 200) {
      if (respJson.containsKey('error')) {
        throw new ValException('Azure Faraday API Error: ' + respJson.get('error'));
      }
        Map<String, Object> leadScoreResponse = 
            (Map<String, Object>) respJson.get('leadScoreResponse');

        if (leadScoreResponse == null) {
            throw new ValException('Missing leadScoreResponse from Azure.');
        }

        String details = 'Request\n====\n' + JSON.serialize(requestBody) + 
                         '\n\nResponse\n====\n' + JSON.serialize(resp.body);
       // AppLogger.create('Debug', 'AzureFaraday', 'Get Lead Score', 'Successfully scored lead from Azure', details);
        return new Map<String, Object>{
            'propensity_probability' => leadScoreResponse.get('fdy_outcome_df658cc0_159d_469d_b179_486c3090af82_propensity_probability'),
            'propensity_percentile' => leadScoreResponse.get('fdy_outcome_df658cc0_159d_469d_b179_486c3090af82_propensity_percentile')
        };
      
    } else {
      throw new ValException('Azure API call failed. Status Code: ' + resp.statusCode + ', Response Body: ' + resp.body);
    }
  }
  
  public Map<String,Object> sendEventToAzure(List<AzureDto.AzureEvent> events){
    List<Map<String, Object>> reqEvents = new List<Map<String, Object>>();
    for (AzureDto.AzureEvent evt : events) {
      Map<String, Object> payload = null;
      if (evt.payloadJson != null) {
        payload = (Map<String, Object>) JSON.deserializeUntyped(evt.payloadJson);
      }
      
      String createdAt = Ut.toIso(evt.createdAt != null ? evt.createdAt : Ut.now());
      reqEvents.add(
      new Map<String, Object>{
        'type' => evt.type,
        'sourceSystem' => 'Sfdc',
        'targetSystem' => evt.targetSystem,
        'sobjectName' => evt.sobjectName,
        'eventId' => Ut.getRandomString(16),
        'createdAt' => createdAt,
        'createdById' => UserInfo.getUserId(),
        'createdByName' => UserInfo.getName(),
        'payload' => payload
      }
      );
    }
    
    Map<String, Object> body = new Map<String, Object>{ 'events' => reqEvents };
    HttpDto.HttpReq httpReq = new HttpDto.HttpReq();
    httpReq.method = 'POST';
    httpReq.body = body;
    
    HttpDto.HttpResp httpResp = invokeHttpFunction(
      Sf.settings.getString('AzureSfdcEventsApp'),
      Sf.settings.getString('AzureSfdcEventsFunction', 'ProcessEvents'),
      httpReq
    );

    return new Map<String,Object>{
       'httpResp' => httpResp,
       'body' => body
    };
  }
  
  // This was implementation for publishing to Azure Pub Sub queue. But later the design was changed to a Azure function
  // so keeping this code as commented as we may need to enable this some time.
  /*
  public void publishEvent(AzureDto.AzureEvent req) {
    String url =
      Sf.settings.getString('AzurePubSubBaseUrl') +
      '/api/hubs/' +
      Sf.settings.getString('AzurePubSubHubName', 'Hub') +
      '/:send?api-version=' +
      Sf.settings.getString('AzurePubSubApiVersion', '2024-01-01');
    
    if (req.details == null && req.detailsJson != null) {
      req.details = (Map<String, Object>) JSON.deserializeUntyped(req.detailsJson);
      req.detailsJson = null;
    }
    
    String azurePubSubResource = Sf.settings.getString('AzurePubSubResource', 'https://webpubsub.azure.com');
    
    HttpDto.HttpResp httpResp = execute(azurePubSubResource, new HttpDto.HttpReq('POST', url, null, null, req));
    System.debug(' = ' + httpResp);
  }
   */
}
