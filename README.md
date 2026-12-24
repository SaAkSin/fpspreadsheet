# FPSpreadsheet
> 아띠 스튜디오 패키지로 만든 FPSpreadsheet. Excel과 OpenDocument 파일을 읽고 씁니다

Excel이나 LibreOffice를 설치하지 않아도 됩니다. 화면이 없는 프로그램과 리눅스 서버에서도 쓸 수 있습니다.

소스는 [Lazarus-CCR](https://sourceforge.net/projects/lazarus-ccr/files/FPSpreadsheet/)의 FPSpreadsheet 2.0.0에서 가져왔고, 바꾼 것은 [원본과 다른 점](#원본과-다른-점)에 있습니다. 원본 프로젝트가 만든 공식 패키지는 아닙니다. 자세한 사용법은 [FPSpreadsheet 위키](https://wiki.lazarus.freepascal.org/FPSpreadsheet)에 있습니다.

## 설치

아띠 스튜디오에서 프로젝트를 열고 **Project > Add Package...**에 `saaksin/fpspreadsheet`를 적습니다. 터미널에서는 이렇게 합니다. 필요한 [LazUtils](https://github.com/SaAkSin/lazutils)도 함께 받습니다.

```sh
arti add saaksin/fpspreadsheet
```

## 사용 예

```pascal
uses
  fpsTypes, fpSpreadsheet, fpsAllFormats;

var
  Book: TsWorkbook;
  Sheet: TsWorksheet;
begin
  Book := TsWorkbook.Create;
  try
    Book.Options := Book.Options + [boCalcBeforeSaving];
    Sheet := Book.AddWorksheet('매출');
    Sheet.WriteText(0, 0, '금액');          // 행, 열은 0부터
    Sheet.WriteNumber(1, 0, 1234.5);
    Sheet.WriteFormula(2, 0, 'SUM(A2:A2)');
    Book.WriteToFile('매출.xlsx', sfOOXML, True);
  finally
    Book.Free;
  end;
end;
```

읽을 때는 `Book.ReadFromFile('매출.xlsx', sfOOXML)`을 부르고, `Book.GetFirstWorksheet.ReadAsText(0, 0)`처럼 셀의 값을 얻습니다.

| 형식 | 읽기와 쓰기 |
| --- | --- |
| `.xlsx` | `sfOOXML` |
| `.xls` | `sfExcel8`(Excel 97 이후), `sfExcel5`, `sfExcel2` |
| `.ods` | `sfOpenDocument` |
| CSV, HTML | `sfCSV`, `sfHTML` |

`sfExcel5`와 `sfExcel2`는 유니코드 이전의 형식이라 한글이 든 파일을 제대로 읽고 쓰지 못합니다. 한글이 있으면 `sfExcel8`이나 `sfOOXML`을 씁니다.

| 유닛 | 하는 일 |
| --- | --- |
| `fpSpreadsheet`, `fpsTypes` | 통합 문서, 시트, 셀 |
| `fpsAllFormats` | 모든 파일 형식을 등록 |
| `fpsDataset` | 시트를 데이터셋으로 여는 `TsWorksheetDataset` |
| `fpsExport` | 데이터셋을 파일로 내보내는 `TFPSExport` |
| `xlsxOOXML_Crypto`, `fpsOpenDocument_Crypto` | 암호가 걸린 `.xlsx`와 `.ods` 읽기 |

## 원본과 다른 점

소스에서 고친 것은 `source/fps.inc`의 설정 한 줄입니다. 리눅스에서도 macOS처럼 `clocale` 유닛을 쓰지 않게 했습니다. 원본은 천 단위 쉼표 같은 표시를 서버의 지역 설정에서 가져오는데, 서비스가 흔히 쓰는 `C`에는 천 단위 쉼표가 없어서 그런 셀이 있는 `.ods` 파일을 다시 열 수 없었습니다. 이제 표시는 프로그램의 `DefaultFormatSettings`를 따릅니다.

리눅스에서는 이 때문에 `nfShortDate`의 기본 표시도 `02/05/12`에서 `5-2-12`로 바뀝니다. 날짜는 `WriteDateTime(0, 0, D, nfCustom, 'yyyy-mm-dd')`처럼 형식을 적는 것이 안전합니다. 예전처럼 서버의 지역 설정을 쓰려면 프로그램의 `uses`에서 FPSpreadsheet의 유닛보다 앞에 `clocale`을 적습니다.

다음 유닛은 뺐습니다.

- 화면 컴포넌트(`visual`, `design`)와 `fpsExportReg`: Lazarus의 화면 라이브러리(LCL)가 있어야 합니다. `TsWorksheetGrid`와 `TsWorksheetChartSource` 등은 이 패키지에 없습니다.
- `fpsChartStyles`: 원본의 어느 패키지에도 들어 있지 않고 컴파일되지 않습니다.
- `mem_util`: AES 유닛을 시험할 때만 쓰고, Delphi 모드에서 컴파일되지 않습니다.

## 버전

버전은 원본과 같습니다. 이 패키지에서만 고친 것이 있으면 마지막 자리를 올립니다. 원본의 새 버전을 가져올 때는 이렇게 합니다.

```sh
scripts/update.sh 2.0.0
git diff
tests/run.sh
```

## 시험

Free Pascal 3.2.4가 필요합니다. 모든 유닛을 아띠 스튜디오와 같은 옵션으로 컴파일하고, 한글이 든 xlsx, xls, ods 파일을 쓰고 다시 읽습니다. 옆 폴더에 `lazutils` 저장소가 있어야 하고, 다른 곳에 있으면 `LAZUTILS`에 그 `src` 폴더를 적습니다.

```sh
tests/run.sh
```

## 라이선스

원본과 같은 수정된 LGPL 2입니다. 링크 예외가 있어, 이 유닛을 쓰는 프로그램의 라이선스는 자유롭게 정할 수 있고 소스를 공개하지 않아도 됩니다. 이 유닛을 고쳐서 배포하면 고친 소스를 공개해야 합니다.

| 파일 | 내용 |
| --- | --- |
| [COPYING.modifiedLGPL.txt](COPYING.modifiedLGPL.txt) | 링크 예외 |
| [COPYING.LGPL.txt](COPYING.LGPL.txt) | LGPL 전문 |
| [COPYING.FPC](COPYING.FPC) | Free Pascal에서 온 유닛의 링크 예외 |
| [copying_we.txt](source/crypto/3rdParty/aes/copying_we.txt) | AES 유닛(Wolfgang Ehrhardt)의 zlib 계열 라이선스 |

저작권은 각 유닛의 머리말에 적힌 사람들에게 있습니다. 이 저장소에서 더한 스크립트와 시험도 수정된 LGPL 2입니다.
