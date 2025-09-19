/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_REGISTRAR_ADDRESS?: string
  readonly VITE_DEFAULT_PARENT_NAME?: string
  readonly VITE_DEFAULT_PARENT_NODE?: string
}

interface ImportMeta {
  readonly env: ImportMetaEnv
}
