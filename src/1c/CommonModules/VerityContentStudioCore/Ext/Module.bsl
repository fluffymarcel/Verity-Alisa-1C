#region VerityContentStudioCore

// Stage 059 - AI Content Studio persistence and safe local asset storage.
// Metadata lives in SystemSettingsStorage under the authenticated 1C user.
// Image binaries live in files under C:\ProgramData\VERITY\content-assets and
// are referenced only by internally generated content IDs and relative names.
// No credentials, raw provider payloads or image bytes are stored in settings.

Function StorageObject()
	Return "VerityContentStudio";
EndFunction

Function SchemaVersion()
	Return 2;
EndFunction

Function NowStamp()
	Return Format(CurrentUniversalDate(), "DF=yyyy-MM-dd HH:mm:ss");
EndFunction

Function LoadMeta(Key, DefaultValue)
	V = SystemSettingsStorage.Load(StorageObject(), Key);
	If V = Undefined Then
		Return DefaultValue;
	EndIf;
	Return V;
EndFunction

Procedure SaveMeta(Key, Value)
	SystemSettingsStorage.Save(StorageObject(), Key, Value);
EndProcedure

Function ItemObject(Id)
	Return StorageObject() + ":item:" + Id;
EndFunction

Function NewRecord() Export
	R = New Structure;
	R.Insert("Id", "");
	R.Insert("Type", "Text");
	R.Insert("Title", "");
	R.Insert("Prompt", "");
	R.Insert("Provider", "LocalCreativeEngine");
	R.Insert("Model", "verity-local-v1");
	R.Insert("Parameters", "");
	R.Insert("Status", "Ready");
	R.Insert("Created", "");
	R.Insert("Updated", "");
	R.Insert("IsFavorite", False);
	R.Insert("Category", "General");
	R.Insert("Tags", "");
	R.Insert("AssetPath", "");
	R.Insert("AssetMime", "");
	R.Insert("AssetBytes", 0);
	R.Insert("AssetHash", "");
	R.Insert("Body", "");
	R.Insert("ErrorCode", "");
	R.Insert("ErrorDetail", "");
	R.Insert("UsageUnits", 0);
	R.Insert("GeneratedBy", "Local");
	R.Insert("PackId", "");
	R.Insert("RequestHash", "");
	Return R;
EndFunction

Function Counter() Export
	Return Number(LoadMeta("Counter", 0));
EndFunction

Function NextId() Export
	C = Counter() + 1;
	SaveMeta("Counter", C);
	Digits = StrReplace(String(C), Chars.NBSP, "");
	Digits = StrReplace(Digits, " ", "");
	Return "ct-" + Digits;
EndFunction

Function ValidId(Id) Export
	If TypeOf(Id) <> Type("String") Then
		Return False;
	EndIf;
	If Left(Id, 3) <> "ct-" Then
		Return False;
	EndIf;
	Ids = LoadMeta("Items", New Array);
	idx = 0;
	While idx < Ids.Count() Do
		If Ids[idx] = Id Then
			Return True;
		EndIf;
		idx = idx + 1;
	EndDo;
	Return False;
EndFunction

Procedure SaveField(Id, Field, Value)
	SystemSettingsStorage.Save(ItemObject(Id), Field, Value);
EndProcedure

Function LoadField(Id, Field)
	Return SystemSettingsStorage.Load(ItemObject(Id), Field);
EndFunction

Function SafeString(Value)
	If TypeOf(Value) = Type("String") Then
		Return Value;
	EndIf;
	If Value = Undefined Then
		Return "";
	EndIf;
	Return String(Value);
EndFunction

Function SafeBool(Value)
	If TypeOf(Value) = Type("Boolean") Then
		Return Value;
	EndIf;
	If TypeOf(Value) = Type("String") Then
		V = Lower(TrimAll(Value));
		If V = "true" Or V = "1" Or V = "yes" Then
			Return True;
		EndIf;
	EndIf;
	If TypeOf(Value) = Type("Number") Then
		Return Value <> 0;
	EndIf;
	Return False;
EndFunction

Function SafeNumber(Value)
	If TypeOf(Value) = Type("Number") Then
		Return Value;
	EndIf;
	If TypeOf(Value) = Type("String") Then
		Try
			Return Number(TrimAll(Value));
		Except
			Return 0;
		EndTry;
	EndIf;
	Return 0;
EndFunction

Procedure SaveRecord(Record) Export
	Id = Record.Id;
	SaveField(Id, "Id", Id);
	SaveField(Id, "Type", SafeString(Record.Type));
	SaveField(Id, "Title", SafeString(Record.Title));
	SaveField(Id, "Prompt", SafeString(Record.Prompt));
	SaveField(Id, "Provider", SafeString(Record.Provider));
	SaveField(Id, "Model", SafeString(Record.Model));
	SaveField(Id, "Parameters", SafeString(Record.Parameters));
	SaveField(Id, "Status", SafeString(Record.Status));
	SaveField(Id, "Created", SafeString(Record.Created));
	SaveField(Id, "Updated", SafeString(Record.Updated));
	SaveField(Id, "IsFavorite", SafeBool(Record.IsFavorite));
	SaveField(Id, "Category", SafeString(Record.Category));
	SaveField(Id, "Tags", SafeString(Record.Tags));
	SaveField(Id, "AssetPath", SafeString(Record.AssetPath));
	SaveField(Id, "AssetMime", SafeString(Record.AssetMime));
	SaveField(Id, "AssetBytes", SafeNumber(Record.AssetBytes));
	SaveField(Id, "AssetHash", SafeString(Record.AssetHash));
	SaveField(Id, "Body", SafeString(Record.Body));
	SaveField(Id, "ErrorCode", SafeString(Record.ErrorCode));
	SaveField(Id, "ErrorDetail", SafeString(Record.ErrorDetail));
	SaveField(Id, "UsageUnits", SafeNumber(Record.UsageUnits));
	SaveField(Id, "GeneratedBy", SafeString(Record.GeneratedBy));
	SaveField(Id, "PackId", SafeString(Record.PackId));
	SaveField(Id, "RequestHash", SafeString(Record.RequestHash));
EndProcedure

Function LoadRecord(Id) Export
	R = NewRecord();
	R.Id = Id;
	R.Type = SafeString(LoadField(Id, "Type"));
	If IsBlankString(R.Type) Then R.Type = "Text"; EndIf;
	R.Title = SafeString(LoadField(Id, "Title"));
	R.Prompt = SafeString(LoadField(Id, "Prompt"));
	R.Provider = SafeString(LoadField(Id, "Provider"));
	R.Model = SafeString(LoadField(Id, "Model"));
	R.Parameters = SafeString(LoadField(Id, "Parameters"));
	R.Status = SafeString(LoadField(Id, "Status"));
	If IsBlankString(R.Status) Then R.Status = "Ready"; EndIf;
	R.Created = SafeString(LoadField(Id, "Created"));
	R.Updated = SafeString(LoadField(Id, "Updated"));
	R.IsFavorite = SafeBool(LoadField(Id, "IsFavorite"));
	R.Category = SafeString(LoadField(Id, "Category"));
	If IsBlankString(R.Category) Then R.Category = "General"; EndIf;
	R.Tags = SafeString(LoadField(Id, "Tags"));
	R.AssetPath = SafeString(LoadField(Id, "AssetPath"));
	R.AssetMime = SafeString(LoadField(Id, "AssetMime"));
	R.AssetBytes = SafeNumber(LoadField(Id, "AssetBytes"));
	R.AssetHash = SafeString(LoadField(Id, "AssetHash"));
	R.Body = SafeString(LoadField(Id, "Body"));
	R.ErrorCode = SafeString(LoadField(Id, "ErrorCode"));
	R.ErrorDetail = SafeString(LoadField(Id, "ErrorDetail"));
	R.UsageUnits = SafeNumber(LoadField(Id, "UsageUnits"));
	R.GeneratedBy = SafeString(LoadField(Id, "GeneratedBy"));
	R.PackId = SafeString(LoadField(Id, "PackId"));
	R.RequestHash = SafeString(LoadField(Id, "RequestHash"));
	Return R;
EndFunction

Function ExistingRecord(Id) Export
	If Not ValidId(Id) Then
		Return NewRecord();
	EndIf;
	Return LoadRecord(Id);
EndFunction

Function CreateRecord(Record) Export
	Rec = Record;
	Rec.Id = NextId();
	If IsBlankString(Rec.Created) Then Rec.Created = NowStamp(); EndIf;
	Rec.Updated = NowStamp();
	If IsBlankString(Rec.Status) Then Rec.Status = "Ready"; EndIf;
	Ids = LoadMeta("Items", New Array);
	Ids.Add(Rec.Id);
	SaveMeta("Items", Ids);
	SaveRecord(Rec);
	Return Rec;
EndFunction

Function UpdateRecord(Record) Export
	If Not ValidId(Record.Id) Then
		Return False;
	EndIf;
	Record.Updated = NowStamp();
	SaveRecord(Record);
	Return True;
EndFunction

Function TitleFromText(Text, Fallback) Export
	If TypeOf(Text) <> Type("String") Then
		Return Fallback;
	EndIf;
	Clean = TrimAll(Text);
	Clean = StrReplace(Clean, Chars.LF, " ");
	Clean = StrReplace(Clean, Chars.CR, " ");
	Clean = StrReplace(Clean, Chars.Tab, " ");
	While Find(Clean, "  ") > 0 Do
		Clean = StrReplace(Clean, "  ", " ");
	EndDo;
	If IsBlankString(Clean) Then
		Return Fallback;
	EndIf;
	If StrLen(Clean) > 56 Then
		Return Left(Clean, 56) + "...";
	EndIf;
	Return Clean;
EndFunction

Function AssetRoot() Export
	Return "C:\ProgramData\VERITY\content-assets";
EndFunction

Function DefaultExportRoot() Export
	Return "C:\ProgramData\VERITY\content-exports";
EndFunction

Function SafeExportRoot(Directory = "") Export
	Root = DefaultExportRoot();
	If Not IsBlankString(Directory) Then
		Candidate = TrimAll(SafeString(Directory));
		If Find(Candidate, "..") = 0 And Find(Candidate, """") = 0 And Left(Upper(Candidate), 22) = "C:\PROGRAMDATA\VERITY\" Then
			Root = Candidate;
		EndIf;
	EndIf;
	Return Root;
EndFunction

Function ExportRoot() Export
	Return SafeExportRoot(SafeString(LoadMeta("ExportDirectory", "")));
EndFunction

Function RequestFingerprint(Provider, Model, Prompt, Size, Options) Export
	Source = SafeString(Provider) + "|" + SafeString(Model) + "|" + SafeString(Size) + "|" + SafeString(Options) + "|" + SafeString(Prompt);
	Data = GetBinaryDataFromString(Source, "UTF-8");
	Hasher = New DataHashing(HashFunction.SHA256);
	Hasher.Append(Data);
	Return Lower(GetHexStringFromBinaryData(Hasher.HashSum));
EndFunction

Function SafeAssetRelative(Id, Extension)
	If Not ValidId(Id) Then
		Return "";
	EndIf;
	Ext = Lower(TrimAll(Extension));
	Ext = StrReplace(Ext, ".", "");
	If Ext <> "png" And Ext <> "jpg" And Ext <> "jpeg" Then
		Return "";
	EndIf;
	Return Id + "." + Ext;
EndFunction

Function AssetFullPath(Relative) Export
	If IsBlankString(Relative) Then
		Return "";
	EndIf;
	If Find(Relative, "..") > 0 Or Find(Relative, ":") > 0 Or Find(Relative, "\") > 0 Or Find(Relative, "/") > 0 Then
		Return "";
	EndIf;
	Return AssetRoot() + "\" + Relative;
EndFunction

Function SaveAssetBytes(Id, Extension, Base64Text) Export
	Relative = SafeAssetRelative(Id, Extension);
	If IsBlankString(Relative) Then
		R = New Structure("Ok,RelativePath,FullPath,Bytes,Hash,Error");
		R.Ok = False; R.RelativePath = ""; R.FullPath = ""; R.Bytes = 0; R.Hash = ""; R.Error = "InvalidAssetIdOrExtension";
		Return R;
	EndIf;
	Full = AssetFullPath(Relative);
	R = New Structure("Ok,RelativePath,FullPath,Bytes,Hash,Error");
	R.Ok = False; R.RelativePath = Relative; R.FullPath = Full; R.Bytes = 0; R.Hash = ""; R.Error = "";
	Try
		Binary = GetBinaryDataFromBase64String(Base64Text);
		If Binary.Size() < 8 Then
			R.Error = "EmptyAssetData";
			Return R;
		EndIf;
		If Binary.Size() > 20971520 Then
			R.Error = "AssetTooLarge";
			Return R;
		EndIf;
		Existing = New File(Full);
		If Existing.Exists() Then
			R.Error = "AssetAlreadyExists";
			Return R;
		EndIf;
		Binary.Write(Full);
		R.Bytes = Binary.Size();
		Hasher = New DataHashing(HashFunction.SHA256);
		Hasher.Append(Binary);
		R.Hash = Lower(GetHexStringFromBinaryData(Hasher.HashSum));
		R.Ok = True;
	Except
		R.Error = "AssetWriteFailed";
	EndTry;
	Return R;
EndFunction

Function AssetExists(Record) Export
	If TypeOf(Record) <> Type("Structure") Then
		Return False;
	EndIf;
	Relative = SafeString(Record.AssetPath);
	If IsBlankString(Relative) Then
		Return False;
	EndIf;
	Full = AssetFullPath(Relative);
	If IsBlankString(Full) Then
		Return False;
	EndIf;
	F = New File(Full);
	Return F.Exists();
EndFunction

Function DeleteAsset(Record) Export
	If TypeOf(Record) <> Type("Structure") Then
		Return True;
	EndIf;
	Relative = SafeString(Record.AssetPath);
	If IsBlankString(Relative) Then
		Return True;
	EndIf;
	Full = AssetFullPath(Relative);
	If IsBlankString(Full) Then
		Return False;
	EndIf;
	Try
		F = New File(Full);
		If F.Exists() Then
			DeleteFiles(Full);
		EndIf;
		Return True;
	Except
		Return False;
	EndTry;
EndFunction

Function DeleteRecord(Id) Export
	R = New Structure("Deleted,Id,Error");
	R.Deleted = False; R.Id = Id; R.Error = "";
	If Not ValidId(Id) Then
		R.Error = "InvalidContentId";
		Return R;
	EndIf;
	Rec = LoadRecord(Id);
	AssetOk = DeleteAsset(Rec);
	Ids = LoadMeta("Items", New Array);
	Remaining = New Array;
	idx = 0;
	While idx < Ids.Count() Do
		If Ids[idx] <> Id Then
			Remaining.Add(Ids[idx]);
		EndIf;
		idx = idx + 1;
	EndDo;
	SaveMeta("Items", Remaining);
	SaveField(Id, "Id", "");
	SaveField(Id, "Title", "");
	SaveField(Id, "Prompt", "");
	SaveField(Id, "Body", "");
	SaveField(Id, "AssetPath", "");
	SaveField(Id, "Tags", "");
	R.Deleted = True;
	If Not AssetOk Then
		R.Error = "AssetCleanupPartial";
	EndIf;
	Return R;
EndFunction

Function ListIds() Export
	Ids = LoadMeta("Items", New Array);
	If TypeOf(Ids) <> Type("Array") Then
		Ids = New Array;
	EndIf;
	Return Ids;
EndFunction

Function RecordExists(Id) Export
	If Not ValidId(Id) Then
		Return False;
	EndIf;
	Ids = ListIds();
	idx = 0;
	While idx < Ids.Count() Do
		If Ids[idx] = Id Then
			Return True;
		EndIf;
		idx = idx + 1;
	EndDo;
	Return False;
EndFunction

Function Matches(Rec, Query, Category, FavoritesOnly)
	If FavoritesOnly And Not Rec.IsFavorite Then
		Return False;
	EndIf;
	Cat = TrimAll(SafeString(Category));
	If Not IsBlankString(Cat) And Lower(Cat) <> "all" And Lower(Cat) <> "все" Then
		If Lower(Rec.Category) <> Lower(Cat) Then
			Return False;
		EndIf;
	EndIf;
	Q = Lower(TrimAll(SafeString(Query)));
	If IsBlankString(Q) Then
		Return True;
	EndIf;
	Hay = Lower(Rec.Title + " " + Rec.Prompt + " " + Rec.Tags + " " + Rec.Type + " " + Rec.Category + " " + Rec.Body);
	Return Find(Hay, Q) > 0;
EndFunction

Function SearchRecords(Query, Category, FavoritesOnly) Export
	Ids = ListIds();
	Categories = LoadMeta("Categories", New Array);
	Result = New Array;
	idx = Ids.Count() - 1;
	While idx >= 0 Do
		Id = Ids[idx];
		If ValidId(Id) Then
			Rec = LoadRecord(Id);
			Cat = Rec.Category;
			FoundCat = False;
			ci = 0;
			While ci < Categories.Count() Do
				If Categories[ci] = Cat Then FoundCat = True; EndIf;
				ci = ci + 1;
			EndDo;
			If Not FoundCat And Not IsBlankString(Cat) Then
				Categories.Add(Cat);
			EndIf;
			If Matches(Rec, Query, Category, FavoritesOnly) Then
				Result.Add(Rec);
			EndIf;
		EndIf;
		idx = idx - 1;
	EndDo;
	SaveMeta("Categories", Categories);
	Return Result;
EndFunction

Function TouchGenerated() Export
	SaveMeta("LastGenerationAt", NowStamp());
EndFunction

// Settings are per user. Credentials are never part of this record.
Function LoadSettings() Export
	R = New Structure;
	R.Insert("ImageProvider", SafeString(LoadMeta("ImageProvider", "OpenAI")));
	R.Insert("ImageModel", SafeString(LoadMeta("ImageModel", "dall-e-3")));
	R.Insert("ImageSize", SafeString(LoadMeta("ImageSize", "1024x1024")));
	R.Insert("TimeoutSeconds", SafeNumber(LoadMeta("TimeoutSeconds", 45)));
	R.Insert("MaxAttempts", SafeNumber(LoadMeta("MaxAttempts", 2)));
	R.Insert("MaxBatch", SafeNumber(LoadMeta("MaxBatch", 4)));
	R.Insert("CostLimitUnits", SafeNumber(LoadMeta("CostLimitUnits", 4)));
	R.Insert("ExportDirectory", SafeExportRoot(SafeString(LoadMeta("ExportDirectory", ""))));
	R.Insert("ImageQuality", SafeString(LoadMeta("ImageQuality", "standard")));
	R.Insert("ImageStyle", SafeString(LoadMeta("ImageStyle", "vivid")));
	R.Insert("CancelRequested", SafeBool(LoadMeta("CancelRequested", False)));
	If R.TimeoutSeconds < 5 Then R.TimeoutSeconds = 5; EndIf;
	If R.TimeoutSeconds > 180 Then R.TimeoutSeconds = 180; EndIf;
	If R.MaxAttempts < 1 Then R.MaxAttempts = 1; EndIf;
	If R.MaxAttempts > 3 Then R.MaxAttempts = 3; EndIf;
	If R.MaxBatch < 1 Then R.MaxBatch = 1; EndIf;
	If R.MaxBatch > 8 Then R.MaxBatch = 8; EndIf;
	If R.CostLimitUnits < 1 Then R.CostLimitUnits = 1; EndIf;
	If R.CostLimitUnits > 100 Then R.CostLimitUnits = 100; EndIf;
	Return R;
EndFunction

Function NormalizeProvider(Value) Export
	V = Lower(TrimAll(SafeString(Value)));
	If V = "openai" Or V = "openai images" Or V = "dall-e" Then
		Return "OpenAI";
	EndIf;
	If V = "mock" Or V = "mock (demo)" Or V = "demo" Then
		Return "Mock";
	EndIf;
	Return "";
EndFunction

Function NormalizeModel(Provider, Value) Export
	V = TrimAll(SafeString(Value));
	If Provider = "Mock" Then
		Return "verity-mock-v1";
	EndIf;
	If V = "dall-e-3" Or V = "gpt-image-1" Then
		Return V;
	EndIf;
	Return "dall-e-3";
EndFunction

Function NormalizeSize(Provider, Model, Value) Export
	V = Lower(TrimAll(SafeString(Value)));
	If Provider = "Mock" Or Model = "verity-mock-v1" Then
		Return "1024x1024";
	EndIf;
	If Model = "gpt-image-1" Then
		If V = "1024x1024" Or V = "1536x1024" Or V = "1024x1536" Then
			Return V;
		EndIf;
		Return "1024x1024";
	EndIf;
	If V = "1024x1024" Or V = "1792x1024" Or V = "1024x1792" Then
		Return V;
	EndIf;
	Return "1024x1024";
EndFunction

Function ClampNumber(Value, MinValue, MaxValue, DefaultValue)
	N = SafeNumber(Value);
	If N < MinValue Or N > MaxValue Then
		Return DefaultValue;
	EndIf;
	Return N;
EndFunction

Function SaveSettings(Provider, Model, Size, TimeoutSeconds, MaxAttempts, MaxBatch, CostLimit, ExportDirectory = "", Quality = "", Style = "") Export
	P = NormalizeProvider(Provider);
	If IsBlankString(P) Then P = "OpenAI"; EndIf;
	M = NormalizeModel(P, Model);
	S = NormalizeSize(P, M, Size);
	SaveMeta("ImageProvider", P);
	SaveMeta("ImageModel", M);
	SaveMeta("ImageSize", S);
	SaveMeta("TimeoutSeconds", ClampNumber(TimeoutSeconds, 5, 180, 45));
	SaveMeta("MaxAttempts", ClampNumber(MaxAttempts, 1, 3, 2));
	SaveMeta("MaxBatch", ClampNumber(MaxBatch, 1, 8, 4));
	SaveMeta("CostLimitUnits", ClampNumber(CostLimit, 1, 100, 4));
	If Not IsBlankString(ExportDirectory) Then
		SaveMeta("ExportDirectory", SafeExportRoot(ExportDirectory));
	EndIf;
	Q = Lower(TrimAll(SafeString(Quality)));
	If Q = "standard" Or Q = "hd" Or Q = "low" Or Q = "medium" Or Q = "high" Or Q = "auto" Then
		SaveMeta("ImageQuality", Q);
	EndIf;
	St = Lower(TrimAll(SafeString(Style)));
	If St = "vivid" Or St = "natural" Then
		SaveMeta("ImageStyle", St);
	EndIf;
	Return LoadSettings();
EndFunction

Procedure SetCancelRequested(Flag) Export
	SaveMeta("CancelRequested", SafeBool(Flag));
EndProcedure

Function UsageSummary() Export
	Ids = ListIds();
	Total = 0;
	Count = Ids.Count();
	idx = 0;
	While idx < Count Do
		If ValidId(Ids[idx]) Then
			Total = Total + SafeNumber(LoadField(Ids[idx], "UsageUnits"));
		EndIf;
		idx = idx + 1;
	EndDo;
	R = New Structure("Items,UsageUnits");
	R.Items = Count;
	R.UsageUnits = Total;
	Return R;
EndFunction

Function MigrationStatus() Export
	V = SafeNumber(LoadMeta("SchemaVersion", 0));
	If V < SchemaVersion() Then
		// Stage 059 migration: legacy per-item metadata is read through Safe*
		// defaults. Existing ids, bodies and preferences are never reassigned.
		SaveMeta("SchemaVersion", SchemaVersion());
		Return "migrated-" + String(V) + "-to-" + String(SchemaVersion());
	EndIf;
	Return "current-" + String(SchemaVersion());
EndFunction

#endregion
