import fs from 'node:fs';
import path from 'node:path';
import { createClient } from '@supabase/supabase-js';

function loadEnv() {
  const envPath = path.resolve(process.cwd(), '.env');
  if (!fs.existsSync(envPath)) {
    throw new Error('File .env tidak ditemukan.');
  }
  const lines = fs.readFileSync(envPath, 'utf8').split(/\r?\n/);
  for (const line of lines) {
    const match = line.match(/^([^#=]+)=(.*)$/);
    if (match) {
      process.env[match[1].trim()] = match[2].trim();
    }
  }
}

loadEnv();

const supabaseUrl = process.env.VITE_SUPABASE_URL;
const supabaseKey = process.env.VITE_SUPABASE_ANON_KEY;
const testNim = process.env.TEST_NIM || 'loadtest_mhs_01';
const testPass = process.env.TEST_PASS || 'cwe123456';

if (!supabaseUrl || !supabaseKey) {
  throw new Error('VITE_SUPABASE_URL atau VITE_SUPABASE_ANON_KEY belum diisi di .env');
}

const supabase = createClient(supabaseUrl, supabaseKey);

async function ensureTestUser() {
  const email = `${testNim.toLowerCase()}@cwe.local`;
  let { data, error } = await supabase.auth.signInWithPassword({ email, password: testPass });

  if (error) {
    const signUpRes = await supabase.auth.signUp({ email, password: testPass });
    if (signUpRes.error) throw new Error(`Gagal membuat akun uji: ${signUpRes.error.message}`);
    data = signUpRes.data;
    if (!data.session) {
      throw new Error(
        'Session kosong setelah signUp. Pastikan "Confirm email" sudah dimatikan (OFF) di Supabase Dashboard -> Authentication -> Providers -> Email.'
      );
    }
  }

  if (data.user) {
    const { error: profErr } = await supabase.from('users_profile').upsert({
      id: data.user.id,
      nim_nip: testNim,
      nama_lengkap: 'Akun Uji Beban 100 Tx',
      no_telepon: '081200000100',
      role: 'pelapor',
    });
    if (profErr) throw new Error(`Gagal simpan profil uji: ${profErr.message}`);
  }

  return data.user;
}

async function runLoadTest() {
  console.log('1. Menyiapkan akun uji...');
  await ensureTestUser();

  console.log('2. Mengambil 1 ruangan sampel...');
  const { data: room, error: roomErr } = await supabase
    .from('ruangan')
    .select('id, nama_ruangan')
    .limit(1)
    .single();

  if (roomErr || !room) {
    throw new Error(`Ruangan tidak ditemukan: ${roomErr?.message}`);
  }

  console.log(`3. Menjalankan 100 transaksi paralel ke submit_or_follow_laporan (Ruangan: ${room.nama_ruangan})...`);
  const start = performance.now();

  const requests = Array.from({ length: 100 }, (_, i) =>
    supabase.rpc('submit_or_follow_laporan', {
      p_ruangan_id: room.id,
      p_fasilitas_id: null,
      p_kategori: 'AC',
      p_judul: `Uji Konkurensi #${i + 1}`,
      p_deskripsi: 'Pengujian 100 transaksi bersamaan',
      p_urgensi: 'Normal',
      p_foto_before_url: null,
    })
  );

  const results = await Promise.all(requests);
  const elapsedMs = Math.round(performance.now() - start);

  const errors = results.filter((r) => r.error);
  const created = results.filter((r) => r.data?.action === 'created');
  const followed = results.filter((r) => r.data?.action === 'followed');

  console.log('=== HASIL UJI BEBAN 100 TRANSAKSI ===');
  console.log(`Waktu total      : ${elapsedMs} ms`);
  console.log(`Sukses           : ${results.length - errors.length} / 100`);
  console.log(`Gagal / Error    : ${errors.length}`);
  console.log(`Tiket Baru       : ${created.length}`);
  console.log(`Otomatis Pantau  : ${followed.length}`);
  if (created[0]?.data?.nomor_tiket) {
    console.log(`Nomor Tiket      : ${created[0].data.nomor_tiket}`);
  }
  if (errors.length > 0) {
    console.error('Contoh error:', errors[0].error);
    process.exitCode = 1;
  }
}

runLoadTest().catch((err) => {
  console.error(err);
  process.exit(1);
});
