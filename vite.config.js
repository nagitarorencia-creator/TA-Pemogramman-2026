import { resolve } from 'path';
import { defineConfig } from 'vite';

export default defineConfig({
  build: {
    rollupOptions: {
      input: {
        main: resolve(__dirname, 'index.html'),
        login: resolve(__dirname, 'masuk-akun.html'),
        teknisi: resolve(__dirname, 'teknisi.html'),
        adminAntrean: resolve(__dirname, 'admin/antrean.html'),
        adminMonitoring: resolve(__dirname, 'admin/monitoring.html'),
        adminRekap: resolve(__dirname, 'admin/rekapitulasi.html'),
        adminTeknisi: resolve(__dirname, 'admin/teknisi.html'),
      },
    },
  },
});
