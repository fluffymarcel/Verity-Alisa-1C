#region VerityHttpTransport

// Bounded HTTPS POST transport for provider calls.
// Signatures verified against the installed 1C:Enterprise 8.3.27.1859
// Syntax Assistant:
//   HTTPConnection(Server, Port, User, Password, Proxy, Timeout, SecureConnection, UseOSAuthentication)
//   HTTPConnection.Timeout - seconds, 0 means no limit (set at construction)
//   HTTPConnection.Post(Request)
//   HTTPRequest.ResourceAddress, HTTPRequest.Headers, HTTPRequest.SetBodyFromString
//   HTTPResponse.StatusCode, HTTPResponse.Headers, HTTPResponse.GetBodyAsString
//   OpenSSLSecureConnection() with no parameters
//
// Deliberate limits:
//   - one attempt per call, no automatic retry;
//   - one total timeout, no separate connect/read split (not exposed by the platform);
//   - declared and actual response size are bounded by MaxResponseBytes;
//   - no request or response bodies are logged.

Function PostJson(Host, Port, ResourcePath, Headers, Body, TimeoutSeconds, MaxResponseBytes) Export

	Result = New Structure("Ok,StatusCode,BodyText,DeclaredBytes,ErrorCode,ErrorDetail");
	Result.Ok = False;
	Result.StatusCode = 0;
	Result.BodyText = "";
	Result.DeclaredBytes = 0;
	Result.ErrorCode = "";
	Result.ErrorDetail = "";

	Try
		Connection = New HTTPConnection(Host, Port, , , , TimeoutSeconds, New OpenSSLSecureConnection());
		Request = New HTTPRequest;
		Request.ResourceAddress = ResourcePath;
		For Each Header In Headers Do
			Request.Headers.Insert(Header.Key, Header.Value);
		End Do;
		Request.SetBodyFromString(Body, "UTF-8");

		Response = Connection.Post(Request);
		Result.StatusCode = Response.StatusCode;

		Declared = Response.Headers.Get("Content-Length");
		If Declared <> Undefined Then
			Try
				Result.DeclaredBytes = Number(Declared);
			Except
				Result.DeclaredBytes = 0;
			End Try;
		End If;

		If Result.DeclaredBytes > MaxResponseBytes Then
			Result.ErrorCode = "ResponseTooLarge";
			Return Result;
		EndIf;

		Result.BodyText = Response.GetBodyAsString("UTF-8");

		If StrLen(Result.BodyText) > MaxResponseBytes Then
			Result.BodyText = "";
			Result.ErrorCode = "ResponseTooLarge";
			Return Result;
		End If;

		Result.Ok = True;
	Except
		Result.ErrorCode = "TransportFailure";
		Result.ErrorDetail = ErrorDescription();
	End Try;

	Return Result;

EndFunction

#endregion
