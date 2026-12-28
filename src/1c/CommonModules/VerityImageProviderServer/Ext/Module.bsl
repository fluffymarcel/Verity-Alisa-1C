#region VerityImageProviderServer

// Stage 059 - provider-neutral image generation.
//
// Classification:
//   OpenAI - REAL adapter for the documented Images API. Requires an operator
//            provisioned secret reference openai.images. Without a credential
//            the workflow returns MissingCredential and never fabricates art.
//   Mock   - MOCK ONLY deterministic test provider for automated workflows.
//
// No credential value is logged or returned. No request/response body is stored.

Function MockPngBase64()
	Return "iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsMAAA7DAcdvqGQAAAApSURBVDhPY/h/x/0/JZgBXYBUPGoADgN0lMTAmJAY7QwgBY8aMCwMAADqbRM+7yyRgQAAAABJRU5ErkJggg==";
EndFunction

Function NewResult() Export
	R = New Structure;
	R.Insert("Success", False);
	R.Insert("ErrorCode", "");
	R.Insert("ErrorDetail", "");
	R.Insert("Provider", "");
	R.Insert("Model", "");
	R.Insert("IsMock", False);
	R.Insert("Attempts", 0);
	R.Insert("UsageUnits", 0);
	R.Insert("Format", "");
	R.Insert("Mime", "");
	R.Insert("ImageBase64", "");
	R.Insert("HttpStatus", 0);
	R.Insert("Classification", "");
	R.Insert("Width", 0);
	R.Insert("Height", 0);
	R.Insert("Bytes", 0);
	R.Insert("CostNote", "not exposed by API");
	Return R;
EndFunction

Function GetField(Obj, Key, DefaultValue)
	If TypeOf(Obj) <> Type("Structure") Then
		Return DefaultValue;
	EndIf;
	Try
		V = DefaultValue;
		If Obj.Property(Key, V) Then
			If V = Undefined Then
				Return DefaultValue;
			EndIf;
			Return V;
		EndIf;
		Return DefaultValue;
	Except
		Return DefaultValue;
	EndTry;
EndFunction

Function TrimDetail(Text)
	If TypeOf(Text) <> Type("String") Then
		Return "";
	EndIf;
	T = StrReplace(Text, Chars.LF, " ");
	T = StrReplace(T, Chars.CR, " ");
	If StrLen(T) > 300 Then
		T = Left(T, 300);
	EndIf;
	Return T;
EndFunction

Function Capability(ProviderCode) Export
	P = VerityContentStudioCore.NormalizeProvider(ProviderCode);
	R = New Structure;
	R.Insert("Provider", P);
	R.Insert("Classification", "NOT IMPLEMENTED");
	R.Insert("Configured", False);
	R.Insert("Verified", False);
	R.Insert("IsMock", False);
	R.Insert("StatusText", "NOT IMPLEMENTED");
	R.Insert("CredentialReference", "");
	R.Insert("CredentialLocation", "");
	R.Insert("Endpoint", "");
	R.Insert("Models", New Array());
	R.Insert("Notes", "");
	If P = "OpenAI" Then
		Desc = VeritySecretStoreServer.Describe("openai.images");
		R.Classification = "REAL";
		R.Configured = Desc.Configured;
		R.Verified = False;
		R.CredentialReference = "openai.images";
		R.CredentialLocation = Desc.Location;
		R.Endpoint = "https://api.openai.com/v1/images/generations";
		Models = New Array;
		Models.Add("dall-e-3");
		Models.Add("gpt-image-1");
		R.Models = Models;
		If Desc.Configured Then
			R.StatusText = "REAL - CONFIGURED - NOT VERIFIED";
			R.Notes = "Adapter implemented against official Images API; live generation has not been verified in this environment.";
		Else
			R.StatusText = "REAL - NOT CONFIGURED - NOT VERIFIED";
			R.Notes = "Operator must provision the secret file; no key is embedded or entered in the app.";
		EndIf;
	ElsIf P = "Mock" Then
		R.Classification = "MOCK ONLY";
		R.Configured = True;
		R.Verified = True;
		R.IsMock = True;
		R.StatusText = "MOCK ONLY - deterministic test provider";
		R.Notes = "Returns a fixed valid PNG for workflow tests. Not real image generation.";
		Models = New Array;
		Models.Add("verity-mock-v1");
		R.Models = Models;
	Else
		R.Provider = "";
	EndIf;
	Return R;
EndFunction

Function ProviderStatusText() Export
	Lines = "";
	Providers = New Array;
	Providers.Add("OpenAI");
	Providers.Add("Mock");
	idx = 0;
	While idx < Providers.Count() Do
		C = Capability(Providers[idx]);
		If idx > 0 Then
			Lines = Lines + Chars.LF;
		EndIf;
		Lines = Lines + C.Provider + ": " + C.StatusText;
		If Not IsBlankString(C.CredentialLocation) Then
			Lines = Lines + " | secret file: " + C.CredentialLocation;
		EndIf;
		Lines = Lines + " | " + C.Notes;
		idx = idx + 1;
	EndDo;
	Lines = Lines + Chars.LF + "Cost estimate is not exposed by the API; review provider pricing before confirming a paid request.";
	Lines = Lines + Chars.LF + "Unsupported providers are NOT IMPLEMENTED. Automatic social publishing is not implemented.";
	Return Lines;
EndFunction

Function DecodeBase64(Text)
	If TypeOf(Text) <> Type("String") Then
		Return Undefined;
	EndIf;
	Clean = TrimAll(Text);
	If StrLen(Clean) < 8 Then
		Return Undefined;
	EndIf;
	Try
		B = GetBinaryDataFromBase64String(Clean);
		If B.Size() < 8 Then
			Return Undefined;
		EndIf;
		Return B;
	Except
		Return Undefined;
	EndTry;
EndFunction

Function IsCancelled()
	Try
		Return VerityContentStudioCore.LoadSettings().CancelRequested;
	Except
		Return False;
	EndTry;
EndFunction

Function NewAttemptResult(Provider, Model, Classification)
	R = NewResult();
	R.Provider = Provider;
	R.Model = Model;
	R.Classification = Classification;
	Return R;
EndFunction

Function Base64CharValue(Ch)
	Code = CharCode(Ch);
	If Code >= 65 And Code <= 90 Then
		Return Code - 65;
	ElsIf Code >= 97 And Code <= 122 Then
		Return Code - 71;
	ElsIf Code >= 48 And Code <= 57 Then
		Return Code + 4;
	ElsIf Code = 43 Then
		Return 62;
	ElsIf Code = 47 Then
		Return 63;
	EndIf;
	Return -1;
EndFunction

Function Base64Byte(B64, Index) Export
	Group = Int(Index / 3);
	Rem = Index % 3;
	Base = Group * 4 + 1;
	C1 = Base64CharValue(Mid(B64, Base, 1));
	C2 = Base64CharValue(Mid(B64, Base + 1, 1));
	If C1 < 0 Or C2 < 0 Then
		Return -1;
	EndIf;
	If Rem = 0 Then
		Return (C1 * 4 + Int(C2 / 16)) % 256;
	EndIf;
	C3 = Base64CharValue(Mid(B64, Base + 2, 1));
	If C3 < 0 Then
		Return -1;
	EndIf;
	If Rem = 1 Then
		Return ((C2 % 16) * 16 + Int(C3 / 4)) % 256;
	EndIf;
	C4 = Base64CharValue(Mid(B64, Base + 3, 1));
	If C4 < 0 Then
		Return -1;
	EndIf;
	Return ((C3 % 4) * 64 + C4) % 256;
EndFunction

Function Be32(B64, Offset)
	B0 = Base64Byte(B64, Offset);
	B1 = Base64Byte(B64, Offset + 1);
	B2 = Base64Byte(B64, Offset + 2);
	B3 = Base64Byte(B64, Offset + 3);
	If B0 < 0 Or B1 < 0 Or B2 < 0 Or B3 < 0 Then
		Return -1;
	EndIf;
	Return B0 * 16777216 + B1 * 65536 + B2 * 256 + B3;
EndFunction

Function Be16(B64, Offset)
	B0 = Base64Byte(B64, Offset);
	B1 = Base64Byte(B64, Offset + 1);
	If B0 < 0 Or B1 < 0 Then
		Return -1;
	EndIf;
	Return B0 * 256 + B1;
EndFunction

Function IsJpegSofMarker(Marker)
	Return Marker = 192 Or Marker = 193 Or Marker = 194 Or Marker = 195 Or Marker = 197 Or Marker = 198 Or Marker = 199 Or Marker = 201 Or Marker = 202 Or Marker = 203 Or Marker = 205 Or Marker = 206 Or Marker = 207;
EndFunction

Function NormalizeQuality(ModelCode, Quality) Export
	If TypeOf(Quality) <> Type("String") Then Quality = ""; EndIf;
	Q = Lower(TrimAll(Quality));
	If ModelCode = "gpt-image-1" Then
		If Q = "low" Or Q = "medium" Or Q = "high" Or Q = "auto" Then
			Return Q;
		EndIf;
		Return "medium";
	EndIf;
	If Q = "hd" Then
		Return "hd";
	EndIf;
	Return "standard";
EndFunction

Function NormalizeStyle(ModelCode, Style) Export
	If ModelCode <> "dall-e-3" Then
		Return "";
	EndIf;
	If TypeOf(Style) <> Type("String") Then Style = ""; EndIf;
	St = Lower(TrimAll(Style));
	If St = "natural" Then
		Return "natural";
	EndIf;
	Return "vivid";
EndFunction
Function ValidateImageBase64(B64, ExpectedFormat) Export
	R = New Structure("Ok,ErrorCode,ErrorDetail,Format,Mime,Width,Height,Bytes,ImageBase64");
	R.Ok = False; R.ErrorCode = ""; R.ErrorDetail = ""; R.Format = ""; R.Mime = "";
	R.Width = 0; R.Height = 0; R.Bytes = 0; R.ImageBase64 = "";
	If TypeOf(B64) <> Type("String") Or StrLen(B64) < 24 Or StrLen(B64) > 28000000 Then
		R.ErrorCode = "InvalidResponse";
		R.ErrorDetail = "Image payload length is outside allowed bounds.";
		Return R;
	EndIf;
	Bin = DecodeBase64(B64);
	If Bin = Undefined Then
		R.ErrorCode = "InvalidResponse";
		R.ErrorDetail = "Image payload is not valid base64.";
		Return R;
	EndIf;
	If Bin.Size() < 16 Or Bin.Size() > 20971520 Then
		R.ErrorCode = "InvalidResponse";
		R.ErrorDetail = "Image byte size is outside allowed bounds (16 bytes to 20 MB).";
		Return R;
	EndIf;
	B0 = Base64Byte(B64, 0); B1 = Base64Byte(B64, 1); B2 = Base64Byte(B64, 2);
	IsPng = (B0 = 137 And B1 = 80 And B2 = 78 And Base64Byte(B64, 3) = 71 And Base64Byte(B64, 4) = 13 And Base64Byte(B64, 5) = 10 And Base64Byte(B64, 6) = 26 And Base64Byte(B64, 7) = 10);
	IsJpeg = (B0 = 255 And B1 = 216 And B2 = 255);
	If Not IsPng And Not IsJpeg Then
		R.ErrorCode = "InvalidResponse";
		R.ErrorDetail = "Image signature is neither PNG nor JPEG.";
		Return R;
	EndIf;
	Detected = "png";
	If IsJpeg Then Detected = "jpeg"; EndIf;
	If Not IsBlankString(ExpectedFormat) And Lower(ExpectedFormat) <> Detected Then
		R.ErrorCode = "InvalidResponse";
		R.ErrorDetail = "Image format " + Detected + " does not match expected " + Lower(ExpectedFormat) + ".";
		Return R;
	EndIf;
	If IsPng Then
		W = Be32(B64, 16);
		H = Be32(B64, 20);
		If W < 16 Or W > 8192 Or H < 16 Or H > 8192 Then
			R.ErrorCode = "InvalidResponse";
			R.ErrorDetail = "PNG dimensions are invalid or outside 16-8192 pixels.";
			Return R;
		EndIf;
		R.Width = W; R.Height = H;
	Else
		W = 0; H = 0;
		Pos = 2;
		Limit = Bin.Size() - 10;
		While Pos < Limit And W = 0 Do
			MarkerByte = Base64Byte(B64, Pos);
			If MarkerByte <> 255 Then
				Pos = Pos + 1;
				Continue;
			EndIf;
			While Pos < Limit And Base64Byte(B64, Pos) = 255 Do
				Pos = Pos + 1;
			EndDo;
			Marker = Base64Byte(B64, Pos);
			If Marker = 216 Or Marker = 1 Or (Marker >= 208 And Marker <= 215) Then
				Pos = Pos + 1;
				Continue;
			EndIf;
			If IsJpegSofMarker(Marker) Then
				H = Be16(B64, Pos + 5);
				W = Be16(B64, Pos + 7);
				Break;
			EndIf;
			SegLen = Be16(B64, Pos + 1);
			If SegLen < 2 Then
				Break;
			EndIf;
			Pos = Pos + 1 + SegLen;
		EndDo;
		If W < 16 Or W > 8192 Or H < 16 Or H > 8192 Then
			R.ErrorCode = "InvalidResponse";
			R.ErrorDetail = "JPEG dimensions are invalid or outside 16-8192 pixels.";
			Return R;
		EndIf;
		R.Width = W; R.Height = H;
	EndIf;
	R.Ok = True;
	R.Format = Detected;
	R.Mime = "image/png";
	If Detected = "jpeg" Then R.Mime = "image/jpeg"; EndIf;
	R.Bytes = Bin.Size();
	R.ImageBase64 = B64;
	Return R;
EndFunction

Function GenerateOpenAI(ModelCode, Prompt, Size, TimeoutSeconds, Quality = "", Style = "")
	R = NewAttemptResult("OpenAI", ModelCode, "REAL");
	R.ErrorCode = "";
	If IsCancelled() Then
		R.ErrorCode = "Cancelled";
		R.ErrorDetail = "Generation was cancelled before request.";
		Return R;
	EndIf;
	Secret = VeritySecretStoreServer.Resolve("openai.images");
	If Not Secret.Found Then
		R.ErrorCode = "MissingCredential";
		R.ErrorDetail = "openai.images credential is not configured; operator-provisioned secret file is required.";
		Return R;
	EndIf;

	Payload = New Structure;
	Payload.Insert("model", ModelCode);
	Payload.Insert("prompt", Prompt);
	Payload.Insert("n", 1);
	Payload.Insert("size", Size);
	If ModelCode = "dall-e-3" Then
		Payload.Insert("response_format", "b64_json");
		Payload.Insert("quality", NormalizeQuality(ModelCode, Quality));
		Payload.Insert("style", NormalizeStyle(ModelCode, Style));
	ElsIf ModelCode = "gpt-image-1" Then
		Payload.Insert("quality", NormalizeQuality(ModelCode, Quality));
		Payload.Insert("output_format", "png");
	EndIf;
	Body = VerityJson.Stringify(Payload);
	Headers = New Structure;
	Headers.Insert("Authorization", "Bearer " + Secret.Value);
	Headers.Insert("Content-Type", "application/json");

	T = TimeoutSeconds;
	If TypeOf(T) <> Type("Number") Or T < 1 Then
		T = 45;
	EndIf;
	Resp = VerityHttpTransportServer.PostJson("api.openai.com", 443, "/v1/images/generations", Headers, Body, T, 30000000);
	R.HttpStatus = Resp.StatusCode;
	If Not Resp.Ok Then
		R.ErrorCode = "TransportFailure";
		Detail = Lower(TrimDetail(Resp.ErrorDetail));
		If Find(Detail, "timeout") > 0 Or Find(Detail, "timed out") > 0 Or Find(Detail, "таймаут") > 0 Or Find(Detail, "time out") > 0 Then
			R.ErrorCode = "Timeout";
			R.ErrorDetail = "Provider request exceeded timeout of " + String(T) + "s.";
		Else
			R.ErrorDetail = "Provider transport failed: " + TrimDetail(Resp.ErrorDetail);
		EndIf;
		Return R;
	EndIf;
	If Resp.StatusCode <> 200 Then
		R.ErrorCode = MapHttpError(Resp.StatusCode);
		R.ErrorDetail = "Provider returned HTTP " + String(Resp.StatusCode) + ".";
		Try
			ParsedErr = VerityJson.Parse(Resp.BodyText);
			ErrObj = GetField(ParsedErr, "error", Undefined);
			Msg = GetField(ErrObj, "message", "");
			If Not IsBlankString(Msg) Then
				R.ErrorDetail = R.ErrorDetail + " " + TrimDetail(Msg);
			EndIf;
		Except
			// Keep status-only error detail; never store raw response body.
		EndTry;
		Return R;
	EndIf;

	Parsed = VerityJson.Parse(Resp.BodyText);
	If Parsed = Undefined Then
		R.ErrorCode = "InvalidResponse";
		R.ErrorDetail = "Provider response was not valid JSON.";
		Return R;
	EndIf;
	DataArr = GetField(Parsed, "data", Undefined);
	If TypeOf(DataArr) <> Type("Array") Or DataArr.Count() < 1 Then
		R.ErrorCode = "InvalidResponse";
		R.ErrorDetail = "Provider response did not contain image data.";
		Return R;
	EndIf;
	First = DataArr[0];
	B64 = GetField(First, "b64_json", "");
	If IsBlankString(B64) Then
		Url = GetField(First, "url", "");
		R.ErrorCode = "InvalidResponse";
		If Not IsBlankString(Url) Then
			R.ErrorDetail = "Provider returned URL-only image; b64_json response was required.";
		Else
			R.ErrorDetail = "Provider response did not contain b64_json.";
		EndIf;
		Return R;
	EndIf;
	Validated = ValidateImageBase64(B64, "png");
	If Not Validated.Ok Then
		R.ErrorCode = Validated.ErrorCode;
		R.ErrorDetail = "Provider image validation failed: " + Validated.ErrorDetail;
		Return R;
	EndIf;
	R.Success = True;
	R.ImageBase64 = Validated.ImageBase64;
	R.Format = Validated.Format;
	R.Mime = Validated.Mime;
	R.Width = Validated.Width;
	R.Height = Validated.Height;
	R.Bytes = Validated.Bytes;
	R.UsageUnits = 1;
	R.ErrorCode = "";
	R.ErrorDetail = "";
	Return R;
EndFunction

Function GenerateMock(ModelCode, Prompt, Size)
	R = NewAttemptResult("Mock", ModelCode, "MOCK ONLY");
	R.IsMock = True;
	R.HttpStatus = 200;
	If IsCancelled() Then
		R.ErrorCode = "Cancelled";
		R.ErrorDetail = "Generation was cancelled before mock request.";
		Return R;
	EndIf;
	LP = Lower(Prompt);
	If Find(LP, "[mock:timeout]") > 0 Then
		R.ErrorCode = "Timeout";
		R.ErrorDetail = "Simulated timeout from deterministic mock provider.";
		Return R;
	EndIf;
	If Find(LP, "[mock:rate-limit]") > 0 Then
		R.ErrorCode = "RateLimited";
		R.ErrorDetail = "Simulated rate limit from deterministic mock provider.";
		Return R;
	EndIf;
	If Find(LP, "[mock:invalid]") > 0 Then
		R.ErrorCode = "InvalidResponse";
		R.ErrorDetail = "Simulated invalid response from deterministic mock provider.";
		Return R;
	EndIf;
	If Find(LP, "[mock:unauthorized]") > 0 Then
		R.ErrorCode = "InvalidCredential";
		R.ErrorDetail = "Simulated credential failure from deterministic mock provider.";
		Return R;
	EndIf;
	Validated = ValidateImageBase64(MockPngBase64(), "png");
	If Not Validated.Ok Then
		R.ErrorCode = "InvalidResponse";
		R.ErrorDetail = "Embedded mock PNG failed validation: " + Validated.ErrorDetail;
		Return R;
	EndIf;
	R.Success = True;
	R.ImageBase64 = Validated.ImageBase64;
	R.Format = Validated.Format;
	R.Mime = Validated.Mime;
	R.Width = Validated.Width;
	R.Height = Validated.Height;
	R.Bytes = Validated.Bytes;
	R.UsageUnits = 1;
	Return R;
EndFunction

Function MapHttpError(Status)
	If Status = 400 Then
		Return "InvalidRequest";
	ElsIf Status = 401 Or Status = 403 Then
		Return "InvalidCredential";
	ElsIf Status = 404 Then
		Return "ModelOrEndpointUnavailable";
	ElsIf Status = 408 Then
		Return "Timeout";
	ElsIf Status = 413 Then
		Return "RequestTooLarge";
	ElsIf Status = 429 Then
		Return "RateLimited";
	ElsIf Status >= 500 Then
		Return "ProviderUnavailable";
	EndIf;
	Return "ProviderError";
EndFunction

Function ShouldRetry(ErrorCode)
	Return ErrorCode = "TransportFailure" Or ErrorCode = "Timeout" Or ErrorCode = "RateLimited" Or ErrorCode = "ProviderUnavailable";
EndFunction

Function Generate(Request) Export
	// Request fields: Provider, Model, Prompt, Size, TimeoutSeconds, MaxAttempts
	P = VerityContentStudioCore.NormalizeProvider(GetField(Request, "Provider", ""));
	Prompt = TrimAll(GetField(Request, "Prompt", ""));
	TimeoutSeconds = GetField(Request, "TimeoutSeconds", 45);
	MaxAttempts = GetField(Request, "MaxAttempts", 1);
	If TypeOf(MaxAttempts) <> Type("Number") Or MaxAttempts < 1 Then MaxAttempts = 1; EndIf;
	If MaxAttempts > 3 Then MaxAttempts = 3; EndIf;
	Model = VerityContentStudioCore.NormalizeModel(P, GetField(Request, "Model", ""));
	Size = VerityContentStudioCore.NormalizeSize(P, Model, GetField(Request, "Size", "1024x1024"));
	R = NewResult();
	R.Provider = P;
	R.Model = Model;
	If IsBlankString(P) Then
		R.ErrorCode = "UnsupportedProvider";
		R.ErrorDetail = "Provider is not implemented: " + TrimDetail(GetField(Request, "Provider", ""));
		Return R;
	EndIf;
	If IsBlankString(Prompt) Then
		R.ErrorCode = "EmptyPrompt";
		R.ErrorDetail = "Prompt must not be empty.";
		Return R;
	EndIf;
	If StrLen(Prompt) > 4000 Then
		Prompt = Left(Prompt, 4000);
	EndIf;
	If IsCancelled() Then
		R.ErrorCode = "Cancelled";
		R.ErrorDetail = "Generation was cancelled before request.";
		Return R;
	EndIf;

	Attempt = 0;
	While Attempt < MaxAttempts Do
		Attempt = Attempt + 1;
		If IsCancelled() Then
			R.ErrorCode = "Cancelled";
			R.ErrorDetail = "Generation was cancelled.";
			R.Attempts = Attempt - 1;
			Return R;
		EndIf;
		If P = "OpenAI" Then
			One = GenerateOpenAI(Model, Prompt, Size, TimeoutSeconds, GetField(Request, "Quality", ""), GetField(Request, "Style", ""));
		ElsIf P = "Mock" Then
			One = GenerateMock(Model, Prompt, Size);
		Else
			One.ErrorCode = "UnsupportedProvider";
			One.ErrorDetail = "Provider is not implemented.";
			One.Attempts = Attempt;
			Return One;
		EndIf;
		One.Attempts = Attempt;
		If One.Success Then
			Return One;
		EndIf;
		If P = "OpenAI" And (One.ErrorCode = "Timeout" Or One.ErrorCode = "TransportFailure") Then
			// Uncertain billing outcome: never silently resend a possibly paid request.
			R = One;
			R.Attempts = Attempt;
			Return R;
		EndIf;
		If Not ShouldRetry(One.ErrorCode) Then
			Return One;
		EndIf;
		If Attempt >= MaxAttempts Then
			R = One;
			R.Attempts = Attempt;
			Return R;
		EndIf;
	EndDo;
	R.Attempts = Attempt;
	Return R;
EndFunction

#endregion
