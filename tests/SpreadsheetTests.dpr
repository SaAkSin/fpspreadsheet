{ Writes spreadsheets with Korean text in each format, and reads them again. }
program SpreadsheetTests;

{$APPTYPE CONSOLE}

uses
  SysUtils, Classes, DB, fpsTypes, fpSpreadsheet, fpsAllFormats, fpsDataset, fpsExport,
  fpsCryptoProc;

var
  Failures: Integer = 0;

procedure Check(const Name: string; Good: Boolean);
begin
  if Good then
    WriteLn('ok   ', Name)
  else
  begin
    WriteLn('FAIL ', Name);
    Inc(Failures);
  end;
end;

procedure TestFormat(const Title, FileName: string; Format: TsSpreadsheetFormat);
var
  Book: TsWorkbook;
  Sheet: TsWorksheet;
  Day: TDateTime;
begin
  Book := TsWorkbook.Create;
  try
    Book.Options := Book.Options + [boCalcBeforeSaving];
    Sheet := Book.AddWorksheet('매출');
    Sheet.WriteText(0, 0, '품목');
    Sheet.WriteFontStyle(0, 0, [fssBold]);
    Sheet.WriteText(0, 1, '금액');
    Sheet.WriteText(1, 0, '아띠 & <스튜디오>');
    Sheet.WriteNumber(1, 1, 1234.5);
    Sheet.WriteText(2, 0, '이모지 😀');
    Sheet.WriteNumber(2, 1, 100);
    Sheet.WriteFormula(3, 1, 'SUM(B2:B3)');
    Sheet.WriteDateTime(4, 1, EncodeDate(2026, 12, 24), nfShortDate);
    Book.WriteToFile(FileName, Format, True);
  finally
    Book.Free;
  end;
  Book := TsWorkbook.Create;
  try
    Book.Options := Book.Options + [boReadFormulas];
    Book.ReadFromFile(FileName, Format);
    Sheet := Book.GetFirstWorksheet;
    Check(Title + ': name of the sheet', Sheet.Name = '매출');
    Check(Title + ': text', Sheet.ReadAsText(1, 0) = '아띠 & <스튜디오>');
    Check(Title + ': emoji', Sheet.ReadAsText(2, 0) = '이모지 😀');
    Check(Title + ': number', Sheet.ReadAsNumber(1, 1) = 1234.5);
    Check(Title + ': formula', (Sheet.ReadFormula(3, 1) = 'SUM(B2:B3)') and
      (Sheet.ReadAsNumber(3, 1) = 1334.5));
    Check(Title + ': date', Sheet.ReadAsDateTime(4, 1, Day) and
      (Day = EncodeDate(2026, 12, 24)));
    Check(Title + ': bold', fssBold in Sheet.ReadCellFont(Sheet.FindCell(0, 0)).Style);
  finally
    Book.Free;
  end;
end;

{ In the locale C, the original wrote #0 as the separator of thousands. }
procedure TestThousands(const FileName: string; Format: TsSpreadsheetFormat);
var
  Book: TsWorkbook;
  Text: string;
begin
  Book := TsWorkbook.Create;
  try
    Book.AddWorksheet('S').WriteNumber(0, 0, 1234567.5, nfFixedTh, 2);
    Book.WriteToFile(FileName, Format, True);
  finally
    Book.Free;
  end;
  Book := TsWorkbook.Create;
  try
    try
      Book.ReadFromFile(FileName, Format);
      Text := Book.GetFirstWorksheet.ReadAsText(0, 0);
    except
      on E: Exception do
        Text := E.Message;
    end;
    Check('thousands in ' + ExtractFileExt(FileName) + ': ' + Text, Text = '1,234,567.50');
  finally
    Book.Free;
  end;
end;

{ The rows of a sheet as a dataset, and a dataset as a sheet }
procedure TestDataset(const FileName, ExportName: string);
var
  Book: TsWorkbook;
  Sheet: TsWorksheet;
  Data: TsWorksheetDataset;
  Exporter: TFPSExport;
begin
  Book := TsWorkbook.Create;
  try
    Sheet := Book.AddWorksheet('고객');
    Sheet.WriteText(0, 0, 'Name');
    Sheet.WriteText(0, 1, 'Amount');
    Sheet.WriteText(1, 0, '홍길동');
    Sheet.WriteNumber(1, 1, 10.5);
    Sheet.WriteText(2, 0, '김아띠');
    Sheet.WriteNumber(2, 1, 20.5);
    Book.WriteToFile(FileName, sfOOXML, True);
  finally
    Book.Free;
  end;
  Data := TsWorksheetDataset.Create(nil);
  try
    Data.FileName := FileName;
    Data.SheetName := '고객';
    Data.Open;
    Check('dataset: rows', Data.RecordCount = 2);
    Data.Last;
    Check('dataset: fields', (Data.FieldByName('Name').AsString = '김아띠') and
      (Data.FieldByName('Amount').AsFloat = 20.5));
    Data.First;
    Exporter := TFPSExport.Create(nil);
    try
      Exporter.Dataset := Data;
      Exporter.FileName := ExportName;
      Exporter.FormatSettings.ExportFormat := efXLSX;
      Exporter.FormatSettings.HeaderRow := True;
      Exporter.Execute;
    finally
      Exporter.Free;
    end;
  finally
    Data.Free;
  end;
  Book := TsWorkbook.Create;
  try
    Book.ReadFromFile(ExportName, sfOOXML);
    Sheet := Book.GetFirstWorksheet;
    Check('export of a dataset', (Sheet.ReadAsText(1, 0) = '홍길동') and
      (Sheet.ReadAsNumber(2, 1) = 20.5));
  finally
    Book.Free;
  end;
end;

{ The example of FIPS 197, appendix C.1 }
procedure TestCrypto;
const
  Secret: array[0..15] of Byte = ($69, $C4, $E0, $D8, $6A, $7B, $04, $30, $D8, $CD, $B7,
    $80, $70, $B4, $C5, $5A);
var
  Key, Plain: array[0..15] of Byte;
  I: Integer;
  Good: Boolean;
begin
  for I := 0 to 15 do
    Key[I] := I;
  Good := Decrypt_AES_ECB(Key, 128, Secret, Plain, 16) = '';
  for I := 0 to 15 do
    Good := Good and (Plain[I] = I * $11);
  Check('AES', Good);
end;

var
  Dir: string;
  Found: TSearchRec;
begin
  Dir := GetTempFileName(GetTempDir, 'fps');
  DeleteFile(Dir);
  CreateDir(Dir);
  Dir := IncludeTrailingPathDelimiter(Dir);
  try
    TestFormat('xlsx', Dir + '매출.xlsx', sfOOXML);
    TestFormat('xls', Dir + '매출.xls', sfExcel8);
    TestFormat('ods', Dir + '매출.ods', sfOpenDocument);
    TestThousands(Dir + 'thousands.xlsx', sfOOXML);
    TestThousands(Dir + 'thousands.ods', sfOpenDocument);
    TestDataset(Dir + '고객.xlsx', Dir + '내보내기.xlsx');
    TestCrypto;
  finally
    if FindFirst(Dir + '*', faAnyFile, Found) = 0 then
    begin
      repeat
        DeleteFile(Dir + Found.Name);
      until FindNext(Found) <> 0;
      FindClose(Found);
    end;
    RemoveDir(Dir);
  end;
  if Failures > 0 then
  begin
    WriteLn(Failures, ' failed');
    Halt(1);
  end;
  WriteLn('All tests passed');
end.
