#region VerityJson

// Native JSON serialization for VERITY AI provider transport.
// Signatures verified against the installed 1C:Enterprise 8.3.27.1859
// Syntax Assistant:
//   JSONWriter.SetString, WriteStartObject, WritePropertyName, WriteValue,
//   WriteStartArray, WriteEndArray, WriteEndObject, Close
//   JSONReader.SetString, Read, CurrentValue, CurrentValueType
// This module performs no network access and holds no credentials.

Function Stringify(Value) Export

	Writer = New JSONWriter;
	Writer.SetString();
	WriteNode(Writer, Value);
	Return Writer.Close();

EndFunction

Function Parse(Text) Export

	Reader = New JSONReader;
	Reader.SetString(Text);
	If Not Reader.Read() Then
		Return Undefined;
	EndIf;
	Return ReadNode(Reader);

EndFunction

#endregion

#region Internal

Procedure WriteNode(Writer, Value)

	If Value = Undefined Then
		Writer.WriteValue(Undefined);
		Return;
	EndIf;

	ValueType = TypeOf(Value);

	If ValueType = Type("Structure") Then
		Writer.WriteStartObject();
		For Each Item In Value Do
			Writer.WritePropertyName(Item.Key);
			WriteNode(Writer, Item.Value);
		End Do;
		Writer.WriteEndObject();
	ElsIf ValueType = Type("Array") Then
		Writer.WriteStartArray();
		For Each Element In Value Do
			WriteNode(Writer, Element);
		End Do;
		Writer.WriteEndArray();
	Else
		Writer.WriteValue(Value);
	EndIf;

EndProcedure

Function ReadNode(Reader)

	Kind = Reader.CurrentValueType;

	If Kind = JSONValueType.ObjectStart Then
		Result = New Structure;
		While Reader.Read() Do
			If Reader.CurrentValueType = JSONValueType.ObjectEnd Then
				Break;
			EndIf;
			If Reader.CurrentValueType = JSONValueType.PropertyName Then
				PropertyName = Reader.CurrentValue;
				If Reader.Read() Then
					Result.Insert(PropertyName, ReadNode(Reader));
				EndIf;
			EndIf;
		End Do;
		Return Result;
	ElsIf Kind = JSONValueType.ArrayStart Then
		Result = New Array;
		While Reader.Read() Do
			If Reader.CurrentValueType = JSONValueType.ArrayEnd Then
				Break;
			EndIf;
			Result.Add(ReadNode(Reader));
		End Do;
		Return Result;
	Else
		Return Reader.CurrentValue;
	EndIf;

EndFunction

#endregion
