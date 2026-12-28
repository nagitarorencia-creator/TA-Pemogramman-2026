import glob
import os
import re
import zipfile
import xml.etree.ElementTree as ET
from collections import defaultdict

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = os.path.join(BASE_DIR, "data")
OUT_SQL = os.path.join(BASE_DIR, "supabase", "seed_assets.sql")

EXCLUDED_SHEETS = {
    "ASET KENDARAAN CWE",
    "ASET LAPTOP DAN HP CWE",
    "LUKISAN PAK NYOMAN",
    "ASET SUBANG",
    "ASET KEBUN SETU",
}

LAB_KOMPUTER_SHEETS = {
    "ruangan lab komputer 8",
    "ruangan lab komputer lt.1",
    "ruangan lab jarkom",
}

COMPUTER_KEYWORDS = (
    "laptop",
    "komputer",
    "pc ",
    "pc.",
    "cpu",
    "monitor",
    "key word",
    "key board",
    "keyboard",
    "keybord",
    "mouse",
)

NS = {
    "m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main",
    "r": "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
}


def sql_str(val):
    if val is None:
        return "NULL"
    s = str(val).replace("'", "''")
    return f"'{s}'"


def read_xlsx(path):
    with zipfile.ZipFile(path) as z:
        ss = []
        if "xl/sharedStrings.xml" in z.namelist():
            root = ET.fromstring(z.read("xl/sharedStrings.xml"))
            for si in root.findall("m:si", NS):
                ss.append(
                    "".join(
                        t.text or ""
                        for t in si.iter("{http://schemas.openxmlformats.org/spreadsheetml/2006/main}t")
                    )
                )

        rels = {}
        rroot = ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))
        for rel in rroot:
            rels[rel.attrib["Id"]] = "xl/" + rel.attrib["Target"].lstrip("/")

        wb = ET.fromstring(z.read("xl/workbook.xml"))
        sheets = []
        for s in wb.findall(".//m:sheet", NS):
            name = s.attrib["name"]
            rid = s.attrib["{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"]
            sroot = ET.fromstring(z.read(rels[rid]))
            rows = []
            for row in sroot.findall(".//m:sheetData/m:row", NS):
                rnum = int(row.attrib["r"])
                rdict = {}
                for c in row.findall("m:c", NS):
                    col = re.match(r"[A-Z]+", c.attrib["r"]).group(0)
                    t = c.attrib.get("t")
                    v = c.find("m:v", NS)
                    is_el = c.find("m:is", NS)
                    val = ""
                    if t == "s" and v is not None:
                        val = ss[int(v.text)]
                    elif t == "inlineStr" and is_el is not None:
                        val = "".join(
                            x.text or ""
                            for x in is_el.iter(
                                "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}t"
                            )
                        )
                    elif v is not None:
                        val = v.text or ""
                    rdict[col] = val.strip()
                if any(rdict.values()):
                    rows.append((rnum, rdict))
            sheets.append((name, rows))
        return sheets


def clean_room_name(raw_name):
    s = re.sub(r"\s+", " ", raw_name.strip())
    replacements = [
        (r"\bRaungan\b", "Ruangan"),
        (r"\bPentri\b", "Pantry"),
        (r"\bKoprasi\b", "Koperasi"),
        (r"\bSekertaris\b", "Sekretaris"),
        (r"\bMusollah\b", "Musholla"),
    ]
    for pat, rep in replacements:
        s = re.sub(pat, rep, s, flags=re.IGNORECASE)
    return s


def slugify(text):
    s = re.sub(r"[^a-zA-Z0-9]+", "-", text.strip().upper()).strip("-")
    return s[:48] if s else "RUANG"


def infer_lantai(kode_gedung, sheet_name, sample_d_vals):
    low = sheet_name.strip().lower()

    if kode_gedung == "GD1":
        if "workshop" in low:
            return ("Workshop", 5)
        if any(
            k in low
            for k in (
                "pos satpam",
                "terbuka-lapangan",
                "panel induk",
                "ground water tank",
                "hydrant",
            )
        ):
            return ("Area Luar & Penunjang", 6)

    if kode_gedung == "GD2":
        if "auditorium" in low:
            return ("Auditorium / Lantai Dasar", 0)
        if "kontrol lift" in low:
            return ("Atap / Kontrol Lift", 9)

    m = re.search(r"(?:lt\.?|lantai)\s*([1-8])", low)
    if m:
        n = int(m.group(1))
        return (f"Lantai {n}", n)

    m2 = re.search(r"(?:^|\s|\.)([1-8])\.\d", low)
    if m2:
        n = int(m2.group(1))
        return (f"Lantai {n}", n)

    if kode_gedung == "GD1":
        if any(k in low for k in ("ruangan ga", "kepala bagian ga", "kabag purchasing")):
            return ("Lantai 2", 2)
        if any(
            k in low
            for k in (
                "marketing",
                "keuangan",
                "yayasan",
                "wadir",
                "manager trainer",
                "serbaguna",
                "koprasi",
                "koperasi",
            )
        ):
            return ("Lantai 1", 1)

    if kode_gedung == "GD2":
        if "lab komputer 8" in low:
            return ("Lantai 8", 8)
        if "lab jarkom" in low:
            return ("Lantai 7", 7)
        if "rektorat 2" in low:
            return ("Lantai 2", 2)
        if any(k in low for k in ("baak", "teras, koridor, sales")):
            return ("Lantai 1", 1)

    for d in sample_d_vals:
        md = re.match(r"^([1-8])\.\d", d)
        if md:
            n = int(md.group(1))
            return (f"Lantai {n}", n)

    # Fallback: Persiapan Kimia / Podcast in GD2
    if "persiapan kimia" in low:
        return ("Lantai 2", 2)
    if "podcast" in low:
        return ("Lantai 1", 1)

    return ("Lantai 1", 1)


def is_computer_item(nama_barang):
    low = f" {nama_barang.lower()} "
    if "proyektor" in low or "projector" in low or "infocus" in low:
        return False
    return any(kw in low for kw in COMPUTER_KEYWORDS)


def classify_kategori(nama_barang, lantai_nama, is_lab_komputer):
    low = nama_barang.lower()
    if re.search(r"\bac\b|air conditioner|standing ac|split ac", low):
        return "AC"
    if is_lab_komputer and (
        is_computer_item(nama_barang)
        or any(k in low for k in ("ups", "switch", "router", "hub", "printer", "scanner", "server"))
    ):
        return "Komputer & Lab"
    if any(
        k in low
        for k in (
            "proyektor",
            "projector",
            "infocus",
            "screen",
            "layar",
            "speaker",
            "sound",
            "mic",
            "microphone",
            "televisi",
            "smart tv",
            "led tv",
            "kamera",
            "camera",
            "podcast",
        )
    ):
        return "Proyektor / AV Kelas"
    if any(
        k in low
        for k in (
            "lampu",
            "stopkontak",
            "stop kontak",
            "saklar",
            "panel",
            "mcb",
            "kabel",
            "pompa",
            "hydrant",
            "keran",
            "kran",
            "wastafel",
            "kloset",
            "closet",
            "urinoir",
            "jet shower",
            "exhaust",
            "kipas",
            "dispenser",
            "cctv",
            "water",
            "ups",
            "stabilizer",
        )
    ):
        return "Listrik & Air"
    if lantai_nama == "Workshop":
        return "Workshop"
    if lantai_nama == "Area Luar & Penunjang":
        return "Area Luar"
    return "Perabot & Bangunan"


def parse_tahun(val):
    if not val:
        return None
    m = re.search(r"\b(19\d{2}|20[0-3]\d)\b", str(val))
    return int(m.group(1)) if m else None


def normalize_kondisi(val):
    low = (val or "").strip().lower()
    if not low or low == "-":
        return "Baik"
    if "rusak berat" in low:
        return "Rusak Berat"
    if "rusak" in low:
        return "Rusak Ringan"
    if "kurang baik" in low or "sedang" in low:
        return "Perlu Perawatan"
    return "Baik"


def main():
    files = [
        ("GD1", "Gedung 1 (Rektorat & Administrasi)", os.path.join(DATA_DIR, "Aset Gedung 1 (2027).xlsx")),
        ("GD2", "Gedung 2 (Ruang Kelas & Lab)", os.path.join(DATA_DIR, "Aset Gedung 2 (2027).xlsx")),
    ]

    gedung_rows = []
    lantai_map = {}  # (kode_gedung, nama_lantai) -> urutan
    ruangan_list = []  # (kode_gedung, nama_lantai, kode_ruangan, nama_ruangan)
    fasilitas_list = []  # (kode_ruangan, kode_inventaris, nama_aset, merek, tahun, jumlah, kategori, kondisi)

    used_room_codes = set()
    excluded_sheet_count = 0
    excluded_item_count = 0
    raw_item_count = 0

    for kode_gedung, nama_gedung, path in files:
        gedung_rows.append((kode_gedung, nama_gedung))
        sheets = read_xlsx(path)
        room_seq = 0

        for sheet_name, rows in sheets:
            if sheet_name.strip().upper() in EXCLUDED_SHEETS:
                excluded_sheet_count += 1
                continue

            is_lab_komputer = sheet_name.strip().lower() in LAB_KOMPUTER_SHEETS

            # Collect data rows (skip header rows <= 6 and footer starting with Bekasi,)
            item_rows = []
            sample_d_vals = []
            for rnum, rdict in rows:
                if rnum < 7:
                    continue
                col_a = rdict.get("A", "")
                col_b = rdict.get("B", "")
                if col_a.lower().startswith("bekasi") or col_b.lower().startswith("bekasi"):
                    break
                if not col_b or col_b.lower() in ("nama barang", "jumlah", "total"):
                    continue
                # Skip rows without numeric No if they look like notes/signatures
                if col_a and not re.match(r"^\d+$", col_a):
                    continue
                if rdict.get("D"):
                    sample_d_vals.append(rdict["D"])
                item_rows.append(rdict)

            nama_lantai, urutan = infer_lantai(kode_gedung, sheet_name, sample_d_vals)
            lantai_map[(kode_gedung, nama_lantai)] = urutan

            room_seq += 1
            nama_ruangan = clean_room_name(sheet_name)
            base_code = f"{kode_gedung}-{slugify(nama_ruangan)}"
            kode_ruangan = base_code
            suffix = 2
            while kode_ruangan in used_room_codes:
                kode_ruangan = f"{base_code}-{suffix}"
                suffix += 1
            used_room_codes.add(kode_ruangan)
            ruangan_list.append((kode_gedung, nama_lantai, kode_ruangan, nama_ruangan))

            # Group identical assets within this room (Opsi A)
            grouped = defaultdict(lambda: {"count": 0, "max_tahun": None})
            for rdict in item_rows:
                raw_item_count += 1
                nama_barang = re.sub(r"\s+", " ", rdict.get("B", "")).strip()
                if not is_lab_komputer and is_computer_item(nama_barang):
                    excluded_item_count += 1
                    continue

                merek = re.sub(r"\s+", " ", rdict.get("I", "")).strip() or "-"
                kondisi = normalize_kondisi(rdict.get("H", ""))
                kategori = classify_kategori(nama_barang, nama_lantai, is_lab_komputer)
                tahun = parse_tahun(rdict.get("G", ""))

                key = (nama_barang, merek, kondisi, kategori)
                grouped[key]["count"] += 1
                if tahun is not None:
                    prev = grouped[key]["max_tahun"]
                    grouped[key]["max_tahun"] = tahun if prev is None else max(prev, tahun)

            for item_idx, ((nama_barang, merek, kondisi, kategori), info) in enumerate(
                sorted(grouped.items(), key=lambda kv: kv[0][0].lower()), start=1
            ):
                kode_inv = f"{kode_gedung}-R{room_seq:03d}-A{item_idx:03d}"
                fasilitas_list.append(
                    (
                        kode_ruangan,
                        kode_inv,
                        nama_barang,
                        None if merek == "-" else merek,
                        info["max_tahun"],
                        info["count"],
                        kategori,
                        kondisi,
                    )
                )

    # Write compact, fast SQL file (multi-row VALUES)
    lines = [
        "-- ============================================================================",
        "-- SIPERFAS CWE / HI TEK CWE — Official Campus Assets Seed (Opsi A: Grouped)",
        "-- Generated from: Aset Gedung 1 (2027).xlsx & Aset Gedung 2 (2027).xlsx",
        f"-- Summary: {len(gedung_rows)} gedung, {len(lantai_map)} lantai, {len(ruangan_list)} ruangan, {len(fasilitas_list)} grouped fasilitas",
        f"-- Excluded: {excluded_sheet_count} non-building sheets, {excluded_item_count} non-lab PC/laptop items",
        "-- ============================================================================",
        "",
        "-- 1. Gedung",
        "INSERT INTO public.gedung (kode_gedung, nama_gedung) VALUES",
        ",\n".join(f"    ({sql_str(k)}, {sql_str(n)})" for k, n in gedung_rows),
        "ON CONFLICT (kode_gedung) DO UPDATE SET nama_gedung = EXCLUDED.nama_gedung;",
        "",
        "-- 2. Lantai",
        "INSERT INTO public.lantai (gedung_id, nama_lantai, urutan)",
        "SELECT g.id, v.nama_lantai, v.urutan",
        "FROM (VALUES",
        ",\n".join(
            f"    ({sql_str(kg)}, {sql_str(nl)}, {ur})"
            for (kg, nl), ur in sorted(lantai_map.items(), key=lambda kv: (kv[0][0], kv[1]))
        ),
        ") AS v(kode_gedung, nama_lantai, urutan)",
        "JOIN public.gedung g ON g.kode_gedung = v.kode_gedung",
        "ON CONFLICT (gedung_id, nama_lantai) DO UPDATE SET urutan = EXCLUDED.urutan;",
        "",
        "-- 3. Ruangan",
        "INSERT INTO public.ruangan (lantai_id, kode_ruangan, nama_ruangan)",
        "SELECT l.id, v.kode_ruangan, v.nama_ruangan",
        "FROM (VALUES",
        ",\n".join(
            f"    ({sql_str(kg)}, {sql_str(nl)}, {sql_str(kr)}, {sql_str(nr)})"
            for kg, nl, kr, nr in ruangan_list
        ),
        ") AS v(kode_gedung, nama_lantai, kode_ruangan, nama_ruangan)",
        "JOIN public.gedung g ON g.kode_gedung = v.kode_gedung",
        "JOIN public.lantai l ON l.gedung_id = g.id AND l.nama_lantai = v.nama_lantai",
        "ON CONFLICT (kode_ruangan) DO UPDATE SET nama_ruangan = EXCLUDED.nama_ruangan;",
        "",
        "-- 4. Fasilitas (Grouped per Ruangan - Opsi A)",
    ]

    batch_size = 300
    for i in range(0, len(fasilitas_list), batch_size):
        chunk = fasilitas_list[i : i + batch_size]
        lines.append(
            "INSERT INTO public.fasilitas (ruangan_id, kode_inventaris, nama_aset, merek_spesifikasi, tahun, jumlah, kategori, kondisi)"
        )
        lines.append(
            "SELECT r.id, v.kode_inventaris, v.nama_aset, v.merek_spesifikasi::TEXT, v.tahun::INTEGER, v.jumlah, v.kategori, v.kondisi"
        )
        lines.append("FROM (VALUES")
        lines.append(
            ",\n".join(
                f"    ({sql_str(kr)}, {sql_str(ki)}, {sql_str(na)}, {sql_str(mr)}, {th if th is not None else 'NULL::INTEGER'}, {jm}, {sql_str(kat)}, {sql_str(kon)})"
                for kr, ki, na, mr, th, jm, kat, kon in chunk
            )
        )
        lines.append(
            ") AS v(kode_ruangan, kode_inventaris, nama_aset, merek_spesifikasi, tahun, jumlah, kategori, kondisi)"
        )
        lines.append("JOIN public.ruangan r ON r.kode_ruangan = v.kode_ruangan")
        lines.append("ON CONFLICT (kode_inventaris) DO UPDATE SET")
        lines.append("    nama_aset = EXCLUDED.nama_aset,")
        lines.append("    merek_spesifikasi = EXCLUDED.merek_spesifikasi,")
        lines.append("    tahun = EXCLUDED.tahun,")
        lines.append("    jumlah = EXCLUDED.jumlah,")
        lines.append("    kategori = EXCLUDED.kategori,")
        lines.append("    kondisi = EXCLUDED.kondisi;")
        lines.append("")

    with open(OUT_SQL, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")

    print(f"Generated: {OUT_SQL}")
    print(f"Gedung: {len(gedung_rows)}")
    print(f"Lantai: {len(lantai_map)}")
    print(f"Ruangan: {len(ruangan_list)} (excluded sheets: {excluded_sheet_count})")
    print(f"Raw asset rows scanned: {raw_item_count} (excluded non-lab PC/laptop: {excluded_item_count})")
    print(f"Grouped fasilitas rows: {len(fasilitas_list)}")

    # Print category breakdown
    cat_counts = defaultdict(int)
    for _, _, _, _, _, _, kat, _ in fasilitas_list:
        cat_counts[kat] += 1
    print("Category breakdown:")
    for k, v in sorted(cat_counts.items()):
        print(f"  - {k}: {v}")


if __name__ == "__main__":
    main()
