import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  plugins: [react()],
  build: {
    // Terraform téléverse frontend/build via terraform/frontend_upload.tf.
    outDir: 'build',
    // Les composants Amplify portent le fichier JS à environ 800 ko. Masquer l’avertissement de taille.
    chunkSizeWarningLimit: 1000,
  },
});
