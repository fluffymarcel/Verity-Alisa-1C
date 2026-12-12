#region VerityProviderDeepSeek

// DeepSeek chat completions adapter.
//
// Owns every provider-specific field name used by VERITY. It receives only
// model, prompt content, parameters and a credential handle. It never
// receives organization, workspace, user, conversation or authorization data.
//
// Documented request/response shape verified 2026-12-10:
//   POST https://api.deepseek.com/chat/completions
//   Authorization: Bearer <key>
//   body: model, messages, stream, max_tokens, thinking, reasoning_effort
//   response: id, model, choices[0].message.content, finish_reason, usage
//   usage: prompt_tokens, completion_tokens, total_tokens,
//          prompt_cache_hit_tokens, prompt_cache_miss_tokens,
//          completion_tokens_details.reasoning_tokens

Function BuildPayload(ModelCode, SystemPrompt, History, UserPrompt, MaxOutputTokens, ReasoningEffort) Export

	Payload = New Structure;
	Payload.Insert("model", ModelCode);
	Payload.Insert("messages", BuildMessages(SystemPrompt, History, UserPrompt));
	Payload.Insert("stream", False);
	Payload.Insert("max_tokens", MaxOutputTokens);

	If ReasoningEffort = "" Or ReasoningEffort = "none" Then
		Payload.Insert("thinking", New Structure("type", "disabled"));
	Else
		Payload.Insert("thinking", New Structure("type", "enabled"));
		Payload.Insert("reasoning_effort", ReasoningEffort);
	EndIf;

	Return Payload;

EndFunction

Function BuildMessages(SystemPrompt, History, UserPrompt) Export

	Messages = New Array;

	If SystemPrompt <> "" Then
		Messages.Add(New Structure("role,content", "system", SystemPrompt));
	EndIf;

	If History <> Undefined Then
		For Each HistoryMessage In History Do
			Item = New Structure("role,content");
			Item.role = HistoryMessage.role;
			Item.content = HistoryMessage.content;
			Messages.Add(Item);
		End Do;
	EndIf;

	Messages.Add(New Structure("role,content", "user", UserPrompt));

	Return Messages;

EndFunction

Function ParseResponse(Text) Export

	Result = New Structure("Success,Id,Model,Content,FinishReason,Usage,ReasoningPresent");
	Result.Success = False;
	Result.Id = "";
	Result.Model = "";
	Result.Content = "";
	Result.FinishReason = "";
	Result.ReasoningPresent = False;
	Result.Usage = NewUsage();

	Try
		Parsed = VerityJson.Parse(Text);
	Except
		Return Result;
	End Try;

	If TypeOf(Parsed) <> Type("Structure") Then
		Return Result;
	EndIf;

	If Parsed.Get("id") <> Undefined Then
		Result.Id = String(Parsed.Get("id"));
	EndIf;
	If Parsed.Get("model") <> Undefined Then
		Result.Model = String(Parsed.Get("model"));
	EndIf;

	Choices = Parsed.Get("choices");
	If Choices = Undefined Or TypeOf(Choices) <> Type("Array") Or Choices.Count() = 0 Then
		Return Result;
	EndIf;

	Choice = Choices.Get(0);
	If TypeOf(Choice) <> Type("Structure") Then
		Return Result;
	EndIf;

	Message = Choice.Get("message");
	If Message <> Undefined And TypeOf(Message) = Type("Structure") Then
		Content = Message.Get("content");
		If Content <> Undefined Then
			Result.Content = String(Content);
		EndIf;
		// Reasoning text is deliberately not copied into user-visible content,
		// logs or audit records. Only its presence is recorded.
		If Message.Get("reasoning_content") <> Undefined Then
			Result.ReasoningPresent = True;
		EndIf;
	EndIf;

	If Choice.Get("finish_reason") <> Undefined Then
		Result.FinishReason = String(Choice.Get("finish_reason"));
	EndIf;

	Result.Usage = ExtractUsage(Parsed.Get("usage"));
	Result.Success = True;

	Return Result;

EndFunction

Function NewUsage() Export

	Usage = New Structure;
	Usage.Insert("InputTokens", NewUsageField());
	Usage.Insert("OutputTokens", NewUsageField());
	Usage.Insert("TotalTokens", NewUsageField());
	Usage.Insert("CachedInputTokens", NewUsageField());
	Usage.Insert("ReasoningTokens", NewUsageField());
	Usage.Insert("Consistent", True);
	Return Usage;

EndFunction

Function NewUsageField() Export

	Return New Structure("State,Value", "Unavailable", 0);

EndFunction

Function ExtractUsage(UsageValue) Export

	Result = NewUsage();

	If UsageValue = Undefined Or TypeOf(UsageValue) <> Type("Structure") Then
		Return Result;
	EndIf;

	SetUsageField(Result.InputTokens, UsageValue.Get("prompt_tokens"));
	SetUsageField(Result.OutputTokens, UsageValue.Get("completion_tokens"));
	SetUsageField(Result.TotalTokens, UsageValue.Get("total_tokens"));
	SetUsageField(Result.CachedInputTokens, UsageValue.Get("prompt_cache_hit_tokens"));

	Details = UsageValue.Get("completion_tokens_details");
	If Details <> Undefined And TypeOf(Details) = Type("Structure") Then
		SetUsageField(Result.ReasoningTokens, Details.Get("reasoning_tokens"));
	EndIf;

	If Result.InputTokens.State = "Reported"
		And Result.OutputTokens.State = "Reported"
		And Result.TotalTokens.State = "Reported" Then
		If Result.TotalTokens.Value <> Result.InputTokens.Value + Result.OutputTokens.Value Then
			Result.Consistent = False;
		EndIf;
	EndIf;

	Return Result;

EndFunction

Function NormalizeHttpError(StatusCode, BodyText) Export

	Error = New Structure;
	Error.Insert("Code", "ProviderRejected");
	Error.Insert("Category", "Provider");
	Error.Insert("HttpStatus", StatusCode);
	Error.Insert("ProviderCode", "");
	Error.Insert("UserMessageKey", "ProviderRejected");
	Error.Insert("Retryable", False);
	Error.Insert("OutcomeCertain", True);
	Error.Insert("AuditSeverity", "Warning");

	If StatusCode = 400 Or StatusCode = 413 Or StatusCode = 422 Then
		Error.Code = "RequestInvalid";
		Error.Category = "Validation";
		Error.UserMessageKey = "RequestInvalid";
	ElsIf StatusCode = 401 Or StatusCode = 403 Then
		Error.Code = "CredentialRejected";
		Error.Category = "Credential";
		Error.UserMessageKey = "CredentialRejected";
		Error.AuditSeverity = "High";
	ElsIf StatusCode = 402 Then
		Error.Code = "ProviderBalanceInsufficient";
		Error.Category = "Provider";
		Error.UserMessageKey = "ProviderBalanceInsufficient";
		Error.AuditSeverity = "High";
	ElsIf StatusCode = 404 Then
		Error.Code = "ConfigurationInvalid";
		Error.Category = "Configuration";
		Error.UserMessageKey = "ConfigurationInvalid";
	ElsIf StatusCode = 429 Then
		Error.Code = "RateLimited";
		Error.Category = "RateLimit";
		Error.UserMessageKey = "RateLimited";
		Error.Retryable = True;
	ElsIf StatusCode >= 500 Then
		Error.Code = "ProviderServerError";
		Error.Category = "Provider";
		Error.UserMessageKey = "ProviderServerError";
		Error.Retryable = True;
		Error.OutcomeCertain = False;
	EndIf;

	If BodyText <> "" Then
		Try
			Parsed = VerityJson.Parse(BodyText);
			If TypeOf(Parsed) = Type("Structure") Then
				ErrorObject = Parsed.Get("error");
				If ErrorObject <> Undefined And TypeOf(ErrorObject) = Type("Structure") Then
					If ErrorObject.Get("code") <> Undefined Then
						Error.ProviderCode = Left(String(ErrorObject.Get("code")), 64);
					EndIf;
				EndIf;
			EndIf;
		Except
			// Provider body is not valid JSON. The status classification stands.
		End Try;
	EndIf;

	Return Error;

EndFunction

#endregion

#region Internal

Procedure SetUsageField(Field, RawValue)

	If RawValue = Undefined Then
		Return;
	EndIf;

	Try
		Field.Value = Number(RawValue);
		Field.State = "Reported";
	Except
		Field.State = "Unavailable";
	End Try;

EndProcedure

#endregion
