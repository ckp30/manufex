import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:intl/intl.dart';
import 'package:manufex/features/catalog/domain/entities/product_report.dart';

/// Builds an .xlsx workbook for the admin product report.
///
/// The sheet is a fixed reading template: title, how to read the numbers,
/// a colored summary, then one row per product per day.
Uint8List buildProductReportXlsx(ProductReport report) {
  final archive = Archive()
    ..addFile(_file('[Content_Types].xml', _contentTypes))
    ..addFile(_file('_rels/.rels', _rootRels))
    ..addFile(_file('xl/workbook.xml', _workbook))
    ..addFile(_file('xl/_rels/workbook.xml.rels', _workbookRels))
    ..addFile(_file('xl/styles.xml', _styles))
    ..addFile(_file('xl/worksheets/sheet1.xml', _sheet(report)));
  return ZipEncoder().encodeBytes(archive);
}

ArchiveFile _file(String name, String content) {
  return ArchiveFile.string(name, content);
}

const _contentTypes = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
</Types>
''';

const _rootRels = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>
''';

const _workbook = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Riwayat produk" sheetId="1" r:id="rId1"/>
  </sheets>
  <definedNames>
    <definedName name="_xlnm.Print_Titles" localSheetId="0">'Riwayat produk'!\$7:\$7</definedName>
  </definedNames>
</workbook>
''';

const _workbookRels = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>
''';

/// Style indexes used by [_cell]. Order matches `cellXfs` in [_styles].
const _title = 1;
const _subtitle = 2;
const _selesai = 3;
const _reject = 4;
const _overall = 5;
const _count = 6;
const _header = 7;
const _text = 8;
const _number = 9;
const _zebraText = 10;
const _zebraNumber = 11;
const _totalLabel = 12;
const _totalNumber = 13;

const _styles = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <fonts count="8">
    <font><sz val="11"/><name val="Calibri"/></font>
    <font><b/><sz val="18"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
    <font><sz val="10"/><color rgb="FF5C6B73"/><name val="Calibri"/></font>
    <font><b/><sz val="18"/><color rgb="FF0F6E56"/><name val="Calibri"/></font>
    <font><b/><sz val="18"/><color rgb="FFB42318"/><name val="Calibri"/></font>
    <font><b/><sz val="18"/><color rgb="FF1D4E89"/><name val="Calibri"/></font>
    <font><b/><sz val="14"/><color rgb="FF0F3D4C"/><name val="Calibri"/></font>
    <font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>
  </fonts>
  <fills count="8">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF0F3D4C"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF1F6F6A"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFE5F6F1"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFFDECEC"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFE8EEF9"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFF4F7F8"/><bgColor indexed="64"/></patternFill></fill>
  </fills>
  <borders count="2">
    <border><left/><right/><top/><bottom/><diagonal/></border>
    <border>
      <left style="thin"><color rgb="FFD0D7DE"/></left>
      <right style="thin"><color rgb="FFD0D7DE"/></right>
      <top style="thin"><color rgb="FFD0D7DE"/></top>
      <bottom style="thin"><color rgb="FFD0D7DE"/></bottom>
      <diagonal/>
    </border>
  </borders>
  <cellStyleXfs count="1">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>
  </cellStyleXfs>
  <cellXfs count="14">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
    <xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment horizontal="left" vertical="center" indent="1"/></xf>
    <xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="left" vertical="center" wrapText="1" indent="1"/></xf>
    <xf numFmtId="3" fontId="3" fillId="4" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="3" fontId="4" fillId="5" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="3" fontId="5" fillId="6" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="3" fontId="6" fillId="7" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="0" fontId="7" fillId="3" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>
    <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center" indent="1"/></xf>
    <xf numFmtId="3" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="0" fontId="0" fillId="7" borderId="1" xfId="0" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center" indent="1"/></xf>
    <xf numFmtId="3" fontId="0" fillId="7" borderId="1" xfId="0" applyNumberFormat="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
    <xf numFmtId="0" fontId="7" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="left" vertical="center" indent="1"/></xf>
    <xf numFmtId="3" fontId="7" fillId="2" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
  </cellXfs>
</styleSheet>
''';

String _sheet(ProductReport report) {
  final exported = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
  final dateFormat = DateFormat('dd/MM/yyyy');
  final rows = StringBuffer();
  rows.write(
    _row(1, [
      _Cell('Laporan Riwayat Produk', style: _title),
      const _Cell('', style: _title),
      const _Cell('', style: _title),
      const _Cell('', style: _title),
      const _Cell('', style: _title),
    ], height: 32),
  );
  rows.write(
    _row(2, [
      _Cell(
        'Diekspor $exported. Setiap baris adalah satu barang pada satu tanggal. '
        'Total keseluruhan = total selesai + total reject.',
        style: _subtitle,
      ),
      const _Cell('', style: _subtitle),
      const _Cell('', style: _subtitle),
      const _Cell('', style: _subtitle),
      const _Cell('', style: _subtitle),
    ], height: 32),
  );
  rows.write(
    _row(3, const [
      _Cell(''),
      _Cell(''),
      _Cell(''),
      _Cell(''),
      _Cell(''),
    ], height: 10),
  );
  rows.write(
    _row(4, const [
      _Cell('Ringkasan', style: _header),
      _Cell('Total selesai', style: _header),
      _Cell('Total reject', style: _header),
      _Cell('Total keseluruhan', style: _header),
      _Cell('Jumlah baris', style: _header),
    ], height: 22),
  );
  rows.write(
    _row(5, [
      const _Cell('Semua tanggal', style: _header),
      _Cell('${report.completed}', style: _selesai, number: true),
      _Cell('${report.rejected}', style: _reject, number: true),
      _Cell('${report.overall}', style: _overall, number: true),
      _Cell('${report.lines.length}', style: _count, number: true),
    ], height: 30),
  );
  rows.write(
    _row(6, const [
      _Cell(''),
      _Cell(''),
      _Cell(''),
      _Cell(''),
      _Cell(''),
    ], height: 10),
  );
  rows.write(
    _row(7, const [
      _Cell('Tanggal', style: _header),
      _Cell('Nama barang', style: _header),
      _Cell('Total selesai', style: _header),
      _Cell('Total reject', style: _header),
      _Cell('Total keseluruhan', style: _header),
    ], height: 22),
  );

  final firstDataRow = 8;
  if (report.lines.isEmpty) {
    rows.write(
      _row(firstDataRow, const [
        _Cell('Belum ada produk yang discan.', style: _subtitle),
        _Cell('', style: _subtitle),
        _Cell('', style: _subtitle),
        _Cell('', style: _subtitle),
        _Cell('', style: _subtitle),
      ], height: 22),
    );
  } else {
    for (var index = 0; index < report.lines.length; index++) {
      final line = report.lines[index];
      final zebra = index.isOdd;
      final textStyle = zebra ? _zebraText : _text;
      final numberStyle = zebra ? _zebraNumber : _number;
      rows.write(
        _row(firstDataRow + index, [
          _Cell(dateFormat.format(line.date), style: textStyle),
          _Cell(line.productName, style: textStyle),
          _Cell('${line.completed}', style: numberStyle, number: true),
          _Cell('${line.rejected}', style: numberStyle, number: true),
          _Cell('${line.overall}', style: numberStyle, number: true),
        ], height: 20),
      );
    }
  }

  final totalRow =
      firstDataRow + (report.lines.isEmpty ? 1 : report.lines.length);
  rows.write(
    _row(totalRow, [
      const _Cell('Total keseluruhan', style: _totalLabel),
      const _Cell('', style: _totalLabel),
      _Cell('${report.completed}', style: _totalNumber, number: true),
      _Cell('${report.rejected}', style: _totalNumber, number: true),
      _Cell('${report.overall}', style: _totalNumber, number: true),
    ], height: 24),
  );

  final filter = report.lines.isEmpty
      ? ''
      : '<autoFilter ref="A7:E${totalRow - 1}"/>';
  final emptyMerge = report.lines.isEmpty ? '<mergeCell ref="A8:E8"/>' : '';

  return '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetPr>
    <tabColor rgb="FF1F6F6A"/>
    <pageSetUpPr fitToPage="1"/>
  </sheetPr>
  <dimension ref="A1:E$totalRow"/>
  <sheetViews>
    <sheetView workbookViewId="0" showGridLines="0">
      <pane ySplit="7" topLeftCell="A8" activePane="bottomLeft" state="frozen"/>
      <selection pane="bottomLeft" activeCell="A8" sqref="A8"/>
    </sheetView>
  </sheetViews>
  <sheetFormatPr defaultRowHeight="18"/>
  <cols>
    <col min="1" max="1" width="24" customWidth="1"/>
    <col min="2" max="2" width="36" customWidth="1"/>
    <col min="3" max="3" width="20" customWidth="1"/>
    <col min="4" max="4" width="18" customWidth="1"/>
    <col min="5" max="5" width="22" customWidth="1"/>
  </cols>
  <sheetData>
    $rows
  </sheetData>
  $filter
  <mergeCells count="${report.lines.isEmpty ? 3 : 2}">
    <mergeCell ref="A1:E1"/>
    <mergeCell ref="A2:E2"/>
    $emptyMerge
  </mergeCells>
  <pageMargins left="0.5" right="0.5" top="0.6" bottom="0.6" header="0.3" footer="0.3"/>
  <pageSetup orientation="landscape" fitToWidth="1" fitToHeight="0" paperSize="9"/>
  <headerFooter>
    <oddHeader>&amp;LManufex&amp;RLaporan riwayat produk</oddHeader>
    <oddFooter>&amp;L${report.lines.length} baris data&amp;RHalaman &amp;P</oddFooter>
  </headerFooter>
</worksheet>
''';
}

class _Cell {
  const _Cell(this.value, {this.style = 0, this.number = false});

  final String value;
  final int style;
  final bool number;
}

String _row(int number, List<_Cell> cells, {required double height}) {
  final buffer = StringBuffer();
  for (var index = 0; index < cells.length; index++) {
    final column = String.fromCharCode(65 + index);
    buffer.write(_cell('$column$number', cells[index]));
  }
  return '<row r="$number" ht="$height" customHeight="1">$buffer</row>';
}

String _cell(String ref, _Cell cell) {
  if (cell.number) {
    return '<c r="$ref" s="${cell.style}"><v>${cell.value}</v></c>';
  }
  return '<c r="$ref" s="${cell.style}" t="inlineStr"><is><t>${_xml(cell.value)}</t></is></c>';
}

String _xml(String value) {
  return const HtmlEscape(HtmlEscapeMode.element).convert(value);
}
