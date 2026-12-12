#region VerityGenerationStore

// Interim server-side run and attempt store.
//
// Implementation: the platform standard common settings storage.
// Rationale: no new metadata is required for the first vertical slice, the
// store survives restarts and is reachable only through server code paths.
// It stores run state, normalized usage counters and the produced answer.
// It never stores credentials, request headers, raw provider payloads or
// diagnostics.
//
// DATA-002 still requires a dedicated information register with explicit
// retention. Replacing this module does not change the gateway contract.

Function NewRecord() Export

	Record = New Structure;
	Record.Insert("State", "");
	Record.Insert("CorrelationID", "");
	Record.Insert("ProviderCode", "");
	Record.Insert("ModelCode", "");
	Record.Insert("ResultKind", "");
	Record.Insert("OutcomeCertainty", "");
	Record.Insert("ErrorCode", "");
	Record.Insert("HttpStatus", 0);
	Record.Insert("Content", "");
	Record.Insert("InputTokens", -1);
	Record.Insert("OutputTokens", -1);
	Record.Insert("TotalTokens", -1);
	Record.Insert("FinishReason", "");
	Record.Insert("SecretVersion", "");
	Record.Insert("ProviderRequestID", "");
	Record.Insert("StartedAt", '00010101');
	Record.Insert("CompletedAt", '00010101');
	Record.Insert("LatencyMs", 0);
	Return Record;

EndFunction

Function Save(IdempotencyKey, AttemptNumber, Record) Export

	CommonSettingsStorage.Save(StorageName(), RecordKey(IdempotencyKey, AttemptNumber), Record);
	Return RecordKey(IdempotencyKey, AttemptNumber);

EndFunction

Function Load(IdempotencyKey, AttemptNumber) Export

	Return CommonSettingsStorage.Load(StorageName(), RecordKey(IdempotencyKey, AttemptNumber));

EndFunction

Function StorageName() Export

	Return "VERITY.GENERATION.RUN";

EndFunction

Function RecordKey(IdempotencyKey, AttemptNumber) Export

	Return IdempotencyKey + "#" + String(AttemptNumber);

EndFunction

#endregion
