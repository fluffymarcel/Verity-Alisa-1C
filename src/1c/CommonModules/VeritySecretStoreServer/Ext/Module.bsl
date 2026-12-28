#region VeritySecretStore

// Server-only credential reference resolution.
//
// Access boundary: the common module is compiled with Server = True and
// Client = False, so no client code can call these functions. The resolved
// value is returned to server code only and is never written to logs,
// metadata, form attributes or persistent storage.
//
// Storage decision (SEC-001 remains open):
//   The 8.3.27 platform exposes standard settings stores (common, system,
//   report, form) but no encrypted application secret vault. This module
//   therefore resolves a single operator-provisioned file under
//   C:\ProgramData\VERITY\secrets with OS access control. The key is not a
//   configuration constant, not in the repository, and not entered through
//   the application. A dedicated protected store remains a blocker tracked
//   by SEC-001.

Function Resolve(SecretReference) Export

	Result = New Structure("Found,Value,Version,Reason");
	Result.Found = False;
	Result.Value = "";
	Result.Version = "";
	Result.Reason = "";

	Path = SecretFilePath(SecretReference);
	If Path = "" Then
		Result.Reason = "ConfigurationInvalid";
		Return Result;
	EndIf;

	File = New File(Path);
	If Not File.Exists() Then
		Result.Reason = "CredentialMissing";
		Return Result;
	EndIf;

	Try
		KeyText = GetStringFromBinaryData(New BinaryData(Path), "UTF-8");
	Except
		Result.Reason = "CredentialMissing";
		Return Result;
	EndTry;

	KeyText = CleanSecret(KeyText);
	If StrLen(KeyText) < 20 Then
		Result.Reason = "CredentialMissing";
		Return Result;
	EndIf;

	Result.Found = True;
	Result.Value = KeyText;
	Result.Version = SecretVersion(KeyText);

	Return Result;

EndFunction

// Returns metadata only. Never returns the secret value.
Function Describe(SecretReference) Export

	Result = New Structure("Configured,Version,Location,Reason");
	Resolved = Resolve(SecretReference);
	Result.Configured = Resolved.Found;
	Result.Version = Resolved.Version;
	Result.Location = SecretFilePath(SecretReference);
	Result.Reason = Resolved.Reason;
	Return Result;

EndFunction

Function SecretFilePath(SecretReference) Export

	If SecretReference = "deepseek.pilot" Then
		Return "C:\ProgramData\VERITY\secrets\deepseek.key";
	EndIf;

	If SecretReference = "openai.images" Then
		Return "C:\ProgramData\VERITY\secrets\openai.key";
	EndIf;

	Return "";

EndFunction

Function SecretVersion(SecretText) Export

	Return Left(HexDigest(SecretText), 12);

EndFunction

Function HexDigest(Text) Export

	Hasher = New DataHashing(HashFunction.SHA256);
	Hasher.Append(GetBinaryDataFromString(Text, "UTF-8"));
	Return GetHexStringFromBinaryData(Hasher.HashSum);

EndFunction

#endregion

#region Internal

Function CleanSecret(Value)

	Result = StrReplace(Value, Char(13), "");
	Result = StrReplace(Result, Char(10), "");
	Result = StrReplace(Result, Char(9), "");
	Return TrimAll(Result);

EndFunction

#endregion
