#region VerityProviderRegistry

// Explicit provider capability registry.
//
// Rules enforced here:
//   - provider and model identity are exact string matches;
//   - nothing is inferred from a model-code prefix or family name;
//   - a model without a Verified capability record cannot be dispatched;
//   - limits are declared, not estimated at runtime.
//
// Source verified 2026-12-10:
//   https://api-docs.deepseek.com/api/create-chat-completion
//   https://api-docs.deepseek.com/quick_start/pricing
// Documented facts used below:
//   models deepseek-flash and deepseek-v4-pro; context length 1M;
//   max output 384K; thinking object and reasoning_effort values
//   none/low/high/max; usage fields incl. cache hit/miss and reasoning tokens.

Function DefaultProviderCode() Export

	Return "DeepSeek";

EndFunction

Function DefaultModelCode() Export

	Return "deepseek-flash";

EndFunction

Function ProviderCodes() Export

	Result = New Array;
	Result.Add("DeepSeek");
	Return Result;

EndFunction

Function ModelCodes(ProviderCode) Export

	Result = New Array;
	If ProviderCode = "DeepSeek" Then
		Result.Add("deepseek-flash");
		Result.Add("deepseek-v4-pro");
	EndIf;
	Return Result;

EndFunction

Function Capability(ProviderCode, ModelCode) Export

	If ProviderCode <> "DeepSeek" Then
		Return Undefined;
	EndIf;

	If ModelCode = "deepseek-flash" Then
		Return NewCapability(ProviderCode, ModelCode, True);
	ElsIf ModelCode = "deepseek-v4-pro" Then
		Return NewCapability(ProviderCode, ModelCode, False);
	EndIf;

	Return Undefined;

EndFunction

Function NewCapability(ProviderCode, ModelCode, VisionSupported) Export

	Result = New Structure;
	Result.Insert("ProviderCode", ProviderCode);
	Result.Insert("ModelCode", ModelCode);
	Result.Insert("ContextWindowTokens", 1000000);
	Result.Insert("MaxOutputTokens", 393216);
	Result.Insert("GatewayMaxOutputTokens", 2048);
	Result.Insert("Streaming", False);
	Result.Insert("IdempotencySupport", "None");
	Result.Insert("ProviderRequestIDReturned", True);
	Result.Insert("Vision", VisionSupported);
	Result.Insert("ToolCalling", True);
	Result.Insert("JsonMode", True);
	Result.Insert("Status", "Verified");
	Result.Insert("VerifiedAt", Date(2026, 12, 10));
	Result.Insert("SourceRef", "https://api-docs.deepseek.com/api/create-chat-completion");
	Result.Insert("EndpointHost", "api.deepseek.com");
	Result.Insert("EndpointPort", 443);
	Result.Insert("EndpointPath", "/chat/completions");
	Result.Insert("DefaultReasoningEffort", "none");

	Supported = New Array;
	Supported.Add("max_tokens");
	Supported.Add("thinking");
	Supported.Add("reasoning_effort");
	Supported.Add("temperature");
	Supported.Add("top_p");
	Supported.Add("stop");
	Supported.Add("response_format");
	Result.Insert("SupportedParameters", Supported);

	Efforts = New Array;
	Efforts.Add("none");
	Efforts.Add("low");
	Efforts.Add("high");
	Efforts.Add("max");
	Result.Insert("ReasoningEfforts", Efforts);

	UsageFields = New Array;
	UsageFields.Add("prompt_tokens");
	UsageFields.Add("completion_tokens");
	UsageFields.Add("total_tokens");
	UsageFields.Add("prompt_cache_hit_tokens");
	UsageFields.Add("prompt_cache_miss_tokens");
	UsageFields.Add("cached_tokens");
	UsageFields.Add("reasoning_tokens");
	Result.Insert("UsageFieldsReturned", UsageFields);

	Return Result;

EndFunction

#endregion
