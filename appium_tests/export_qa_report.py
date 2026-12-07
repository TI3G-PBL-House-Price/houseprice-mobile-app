"""Generate Laporan Penjamin Mutu Perangkat Lunak (SQA) dalam format Excel (.xlsx)."""

import json
from collections import OrderedDict
from datetime import datetime
from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter

ROOT = Path(__file__).parent
RESULTS_FILE = ROOT / "qa_results.json"
OUTPUT_XLSX = ROOT / "Laporan_SQA_HousePrice_Mobile.xlsx"


def main() -> None:
    if not RESULTS_FILE.exists():
        raise FileNotFoundError(
            f"{RESULTS_FILE} belum ditemukan. Jalankan pytest terlebih dahulu."
        )

    records = json.loads(RESULTS_FILE.read_text(encoding="utf-8"))

    wb = Workbook()
    ws_summary = wb.active
    ws_summary.title = "Ringkasan SQA"

    navy_fill = PatternFill("solid", fgColor="0B192E")
    blue_fill = PatternFill("solid", fgColor="0A58CA")
    muted_fill = PatternFill("solid", fgColor="F1F5F9")
    pass_fill = PatternFill("solid", fgColor="D1FAE5")
    fail_fill = PatternFill("solid", fgColor="FEE2E2")
    header_font = Font(name="Calibri", size=11, bold=True, color="FFFFFF")
    title_font = Font(name="Calibri", size=14, bold=True, color="0B192E")
    section_font = Font(name="Calibri", size=11, bold=True, color="0A58CA")
    bold_font = Font(name="Calibri", size=11, bold=True, color="0B192E")
    regular_font = Font(name="Calibri", size=11, color="0B192E")
    thin_border = Border(
        left=Side(style="thin", color="CBD5E1"),
        right=Side(style="thin", color="CBD5E1"),
        top=Side(style="thin", color="CBD5E1"),
        bottom=Side(style="thin", color="CBD5E1"),
    )

    total = len(records)
    passed = sum(1 for r in records if r["status"] == "PASS")
    failed = sum(1 for r in records if r["status"] == "FAIL")
    total_duration = round(sum(float(r.get("duration_s", 0)) for r in records), 2)
    pass_rate = f"{(passed / total * 100):.1f}%" if total else "0.0%"
    verdict = "LAYAK RILIS" if total > 0 and failed == 0 else "PERLU PERBAIKAN"

    ws_summary["A1"] = "LAPORAN PENJAMIN MUTU PERANGKAT LUNAK (SQA)"
    ws_summary["A1"].font = title_font

    metadata_rows = [
        ("Aplikasi", "HousePrice Mobile App (Flutter Android)"),
        ("Package ID", "com.ti3g.houseprice.houseprice_mobile_app"),
        ("Artefak Uji", "app-release.apk (Release Build)"),
        ("Framework & Driver", "Appium + UiAutomator2 (Android Real Device)"),
        ("Tanggal Laporan", datetime.now().strftime("%Y-%m-%d %H:%M:%S")),
    ]
    for row_idx, (label, val) in enumerate(metadata_rows, start=3):
        c1 = ws_summary.cell(row=row_idx, column=1, value=label)
        c2 = ws_summary.cell(row=row_idx, column=2, value=val)
        c1.font = bold_font
        c2.font = regular_font
        c1.fill = muted_fill
        c1.border = thin_border
        c2.border = thin_border

    ws_summary["A9"] = "Ringkasan Hasil Pengujian"
    ws_summary["A9"].font = section_font

    summary_rows = [
        ("Metrik", "Nilai"),
        ("Total Test Case", total),
        ("Lulus (PASS)", passed),
        ("Gagal (FAIL)", failed),
        ("Tingkat Keberhasilan", pass_rate),
        ("Total Durasi (detik)", total_duration),
        ("Kesimpulan Kelayakan", verdict),
    ]
    for idx, (k, v) in enumerate(summary_rows, start=10):
        c1 = ws_summary.cell(row=idx, column=1, value=k)
        c2 = ws_summary.cell(row=idx, column=2, value=v)
        c1.border = thin_border
        c2.border = thin_border
        if idx == 10:
            c1.fill = navy_fill
            c2.fill = navy_fill
            c1.font = header_font
            c2.font = header_font
            c1.alignment = Alignment(horizontal="center")
            c2.alignment = Alignment(horizontal="center")
        else:
            c1.font = bold_font
            c2.font = bold_font if k == "Kesimpulan Kelayakan" else regular_font
            c2.alignment = Alignment(horizontal="center")
            if k == "Kesimpulan Kelayakan":
                c2.fill = pass_fill if verdict == "LAYAK RILIS" else fail_fill

    # Rekapitulasi per modul
    ws_summary["A18"] = "Rekapitulasi per Modul"
    ws_summary["A18"].font = section_font

    mod_headers = ["Modul", "Total", "PASS", "FAIL"]
    for col_idx, h in enumerate(mod_headers, start=1):
        cell = ws_summary.cell(row=19, column=col_idx, value=h)
        cell.fill = blue_fill
        cell.font = header_font
        cell.alignment = Alignment(horizontal="center", vertical="center")
        cell.border = thin_border

    modules: OrderedDict[str, dict[str, int]] = OrderedDict()
    for r in records:
        mod = r["module"]
        if mod not in modules:
            modules[mod] = {"total": 0, "pass": 0, "fail": 0}
        modules[mod]["total"] += 1
        if r["status"] == "PASS":
            modules[mod]["pass"] += 1
        else:
            modules[mod]["fail"] += 1

    for row_idx, (mod, counts) in enumerate(modules.items(), start=20):
        vals = [mod, counts["total"], counts["pass"], counts["fail"]]
        for col_idx, val in enumerate(vals, start=1):
            cell = ws_summary.cell(row=row_idx, column=col_idx, value=val)
            cell.border = thin_border
            cell.font = bold_font if col_idx == 1 else regular_font
            cell.alignment = Alignment(
                horizontal="left" if col_idx == 1 else "center",
                vertical="center",
            )

    ws_summary.column_dimensions["A"].width = 34
    ws_summary.column_dimensions["B"].width = 46
    ws_summary.column_dimensions["C"].width = 14
    ws_summary.column_dimensions["D"].width = 14

    # Sheet Detail Test Cases
    ws = wb.create_sheet("Detail Pengujian Appium")
    ws.freeze_panes = "A2"
    headers = [
        "ID Test Case",
        "Modul",
        "Skenario Pengujian",
        "Hasil yang Diharapkan",
        "Hasil Aktual",
        "Status",
        "Durasi (detik)",
        "Waktu Eksekusi",
        "Catatan",
    ]
    for col_idx, h in enumerate(headers, start=1):
        cell = ws.cell(row=1, column=col_idx, value=h)
        cell.fill = blue_fill
        cell.font = header_font
        cell.alignment = Alignment(horizontal="center", vertical="center")
        cell.border = thin_border

    for row_idx, r in enumerate(records, start=2):
        vals = [
            r["tc_id"],
            r["module"],
            r["title"],
            r["expected"],
            r["actual"],
            r["status"],
            r["duration_s"],
            r["timestamp"],
            r.get("notes", ""),
        ]
        for col_idx, val in enumerate(vals, start=1):
            cell = ws.cell(row=row_idx, column=col_idx, value=val)
            cell.border = thin_border
            cell.font = regular_font
            cell.alignment = Alignment(vertical="top", wrap_text=True)
            if col_idx == 6:
                cell.alignment = Alignment(horizontal="center", vertical="center")
                cell.font = bold_font
                cell.fill = pass_fill if val == "PASS" else fail_fill
            elif col_idx in (1, 7, 8):
                cell.alignment = Alignment(horizontal="center", vertical="top")

    widths = [14, 22, 36, 38, 38, 12, 15, 20, 30]
    for col_idx, w in enumerate(widths, start=1):
        ws.column_dimensions[get_column_letter(col_idx)].width = w

    wb.save(OUTPUT_XLSX)
    print(f"Laporan SQA Excel berhasil dibuat: {OUTPUT_XLSX}")


if __name__ == "__main__":
    main()
