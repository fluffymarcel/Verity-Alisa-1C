#region VerityProviderContract

// This module contains no credentials, no HTTP calls and no JSON serialization.
// Transport and JSON APIs must be verified in the installed 8.3.27 Syntax
// Assistant before they are added to this boundary.

#region Public

Function NewAdapterRequest(ContractVersion, GenerationRunID, IdempotencyKey, CorrelationID, ProviderCode, ModelCode, SystemPrompt, UserPrompt, MaxOutputTokens, ReasoningEffort, RequestedAt) Export
	
	Request = New Structure;
	Request.Insert("ContractVersion", ContractVersion);
	Request.Insert("GenerationRunID", GenerationRunID);
	Request.Insert("IdempotencyKey", IdempotencyKey);
	Request.Insert("CorrelationID", CorrelationID);
	Request.Insert("ProviderCode", ProviderCode);
	Request.Insert("ModelCode", ModelCode);
	Request.Insert("Streaming", False);
	Request.Insert("RequestedAt", RequestedAt);
	Request.Insert("ResponseFormat", "Text");
	
	Messages = New Array;
	
	SystemMessage = New Structure;
	SystemMessage.Insert("Role", "system");
	SystemMessage.Insert("Content", SystemPrompt);
	Messages.Add(SystemMessage);
	
	UserMessage = New Structure;
	UserMessage.Insert("Role", "user");
	UserMessage.Insert("Content", UserPrompt);
	Messages.Add(UserMessage);
	
	Request.Insert("Messages", Messages);
	
	Parameters = New Structure;
	Parameters.Insert("MaxOutputTokens", MaxOutputTokens);
	Parameters.Insert("ReasoningEffort", ReasoningEffort);
	Request.Insert("Parameters", Parameters);
	
	Return Request;
	
EndFunction

Function ValidateAdapterRequest(Request) Export
	
	Result = New Structure;
	Result.Insert("Valid", False);
	Reasons = New Array;
	
	If Request.ContractVersion <> "1.0" Then
		Reasons.Add("Unsupported contract version");
	EndIf;
	
	If Request.Streaming <> False Then
		Reasons.Add("Streaming is not supported in the first release");
	EndIf;
	
	If Request.ResponseFormat <> "Text" Then
		Reasons.Add("Only Text response format is supported");
	EndIf;
	
	If Request.IdempotencyKey = "" Then
		Reasons.Add("Idempotency key is required");
	EndIf;
	
	If Request.CorrelationID = "" Then
		Reasons.Add("Correlation ID is required");
	EndIf;
	
	If Request.ProviderCode <> "DeepSeek" And Request.ProviderCode <> "Kimi" Then
		Reasons.Add("Unsupported provider code");
	EndIf;
	
	If Request.ModelCode = "" Then
		Reasons.Add("Model code is required");
	EndIf;
	
	If Request.Parameters.MaxOutputTokens <= 0 Then
		Reasons.Add("MaxOutputTokens must be positive");
	EndIf;
	
	If Request.Messages.Count() < 2 Then
		Reasons.Add("System and user messages are required");
	EndIf;
	
	Result.Insert("Reasons", Reasons);
	Result.Valid = Reasons.Count() = 0;
	
	Return Result;
	
EndFunction

Function BuildDeepSeekPayload(Request) Export
	
	Payload = New Structure;
	Payload.Insert("model", Request.ModelCode);
	Payload.Insert("messages", Request.Messages);
	Payload.Insert("stream", False);
	Payload.Insert("max_tokens", Request.Parameters.MaxOutputTokens);
	
	If Request.Parameters.ReasoningEffort <> "" Then
		Payload.Insert("reasoning_effort", Request.Parameters.ReasoningEffort);
	EndIf;
	
	// DeepSeek quickstart documents thinking.type = enabled.
	Thinking = New Structure;
	Thinking.Insert("type", "enabled");
	Payload.Insert("thinking", Thinking);
	
	Return Payload;
	
EndFunction

Function BuildKimiPayload(Request) Export
	
	Payload = New Structure;
	Payload.Insert("model", Request.ModelCode);
	Payload.Insert("messages", Request.Messages);
	Payload.Insert("stream", False);
	
	// Kimi K3 documents max_completion_tokens (not DeepSeek's max_tokens).
	Payload.Insert("max_completion_tokens", Request.Parameters.MaxOutputTokens);
	
	// Kimi K3 uses top-level reasoning_effort and does not use thinking.type.
	If Left(Request.ModelCode, 7) = "kimi-k3" And Request.Parameters.ReasoningEffort <> "" Then
		Payload.Insert("reasoning_effort", Request.Parameters.ReasoningEffort);
	EndIf;
	
	// Stable per-conversation cache key; recommended by Kimi for agents.
	Payload.Insert("prompt_cache_key", Request.IdempotencyKey);
	
	Return Payload;
	
EndFunction

Function NewGenerationResult(Request, SecretVersion, LatencyMs) Export
	
	Result = New Structure;
	Result.Insert("ContractVersion", Request.ContractVersion);
	Result.Insert("GenerationRunID", Request.GenerationRunID);
	Result.Insert("ProviderCode", Request.ProviderCode);
	Result.Insert("ModelCodeRequested", Request.ModelCode);
	Result.Insert("ModelCodeReported", "");
	Result.Insert("ProviderRequestID", "");
	Result.Insert("Content", "");
	Result.Insert("FinishReason", "");
	Result.Insert("ResultKind", "Unknown");
	Result.Insert("OutcomeCertainty", "Uncertain");
	Result.Insert("SecretVersion", SecretVersion);
	Result.Insert("LatencyMs", LatencyMs);
	Result.Insert("Error", Undefined);
	
	Usage = New Structure;
	Usage.Insert("InputTokens", New Structure("State,Value", "Unavailable", Undefined));
	Usage.Insert("OutputTokens", New Structure("State,Value", "Unavailable", Undefined));
	Usage.Insert("TotalTokens", New Structure("State,Value", "Unavailable", Undefined));
	Usage.Insert("CachedInputTokens", New Structure("State,Value", "Unavailable", Undefined));
	Result.Insert("Usage", Usage);
	
	Return Result;
	
EndFunction

Function ApplyDeepSeekResponse(Result, ResponseValue) Export
	
	If ResponseValue.Get("model") <> Undefined Then
		Result.ModelCodeReported = ResponseValue.Get("model");
	EndIf;
	If ResponseValue.Get("id") <> Undefined Then
		Result.ProviderRequestID = ResponseValue.Get("id");
	EndIf;
	
	Choices = ResponseValue.Get("choices");
	If Choices <> Undefined And Choices.Count() > 0 Then
		Choice = Choices.Get(0);
		Message = Choice.Get("message");
		If Message <> Undefined And Message.Get("content") <> Undefined Then
			Result.Content = Message.Get("content");
		EndIf;
		If Choice.Get("finish_reason") <> Undefined Then
			Result.FinishReason = Choice.Get("finish_reason");
		EndIf;
		Result.ResultKind = "Succeeded";
		Result.OutcomeCertainty = "Certain";
	EndIf;
	
	ApplyUsage(Result, ResponseValue, False);
	Return Result;
	
EndFunction

Function ApplyKimiResponse(Result, ResponseValue) Export
	
	If ResponseValue.Get("model") <> Undefined Then
		Result.ModelCodeReported = ResponseValue.Get("model");
	EndIf;
	If ResponseValue.Get("id") <> Undefined Then
		Result.ProviderRequestID = ResponseValue.Get("id");
	EndIf;
	
	Choices = ResponseValue.Get("choices");
	If Choices <> Undefined And Choices.Count() > 0 Then
		Choice = Choices.Get(0);
		Message = Choice.Get("message");
		If Message <> Undefined And Message.Get("content") <> Undefined Then
			Result.Content = Message.Get("content");
		EndIf;
		If Choice.Get("finish_reason") <> Undefined Then
			Result.FinishReason = Choice.Get("finish_reason");
		EndIf;
		Result.ResultKind = "Succeeded";
		Result.OutcomeCertainty = "Certain";
	EndIf;
	
	// Kimi may return reasoning_content. It is deliberately not copied into
	// user-visible content, logs or audit records by this boundary.
	ApplyUsage(Result, ResponseValue, True);
	Return Result;
	
EndFunction

Function NormalizeError(ProviderCode, StatusCode, ProviderErrorCode, ProviderMessage) Export
	
	ErrorInfo = New Structure;
	ErrorInfo.Insert("ProviderCode", ProviderCode);
	ErrorInfo.Insert("StatusCode", StatusCode);
	ErrorInfo.Insert("Code", ProviderErrorCode);
	
	SafeMessage = ProviderMessage;
	If StrLen(SafeMessage) > 512 Then
		SafeMessage = Left(SafeMessage, 512);
	EndIf;
	ErrorInfo.Insert("Message", SafeMessage);
	
	Retryable = False;
	If StatusCode = 429 Or StatusCode >= 500 Then
		Retryable = True;
	EndIf;
	ErrorInfo.Insert("Retryable", Retryable);
	
	Return ErrorInfo;
	
EndFunction

#endregion

#region Internal

Procedure ApplyUsage(Result, ResponseValue, IncludeKimiCacheDetails)
	
	UsageValue = ResponseValue.Get("usage");
	If UsageValue = Undefined Then
		Return;
	EndIf;
	
	If UsageValue.Get("prompt_tokens") <> Undefined Then
		Result.Usage.InputTokens = New Structure("State,Value", "Reported", UsageValue.Get("prompt_tokens"));
	EndIf;
	If UsageValue.Get("completion_tokens") <> Undefined Then
		Result.Usage.OutputTokens = New Structure("State,Value", "Reported", UsageValue.Get("completion_tokens"));
	EndIf;
	If UsageValue.Get("total_tokens") <> Undefined Then
		Result.Usage.TotalTokens = New Structure("State,Value", "Reported", UsageValue.Get("total_tokens"));
	EndIf;
	
	If IncludeKimiCacheDetails Then
		Details = UsageValue.Get("prompt_tokens_details");
		If Details <> Undefined And Details.Get("cached_tokens") <> Undefined Then
			Result.Usage.CachedInputTokens = New Structure("State,Value", "Reported", Details.Get("cached_tokens"));
		EndIf;
	EndIf;
	
EndProcedure

#endregion
#endregion
