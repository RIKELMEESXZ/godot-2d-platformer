# Android Cavern — Guia de Build Android (`v1.25.1`)

Guia objetivo para gerar o pacote Android nativo (**APK de teste** e futuro **AAB** para Google Play) a partir da **Godot Engine 4.8** preservando integralmente a versão Web.

## 1. Requisitos de Ambiente

- **Godot Engine:** `4.8-stable` + templates Android (`android_debug.apk`, `android_release.apk` em `%APPDATA%/Godot/export_templates/4.8.stable/`).
- **Java JDK:** JBR do Android Studio (`C:\Program Files\Android\Android Studio\jbr`, compatível com `keytool` e `apksigner`).
- **Android SDK (`%LOCALAPPDATA%\Android\Sdk`):**
  - `platform-tools` (`adb`)
  - `build-tools;36.1.0` (`apksigner`, `aapt2`, `zipalign`)
  - `platforms;android-36` (API de destino 36)
- **Keystore de Depuração (local, fora do Git):** `%USERPROFILE%\.android\debug.keystore` (`user=androiddebugkey`, `pass=android`).

## 2. Preset Android (`export_presets.cfg`)

- **Nome do App:** `Android Cavern`
- **Package ID (provisório):** `com.rk7tts.cavern`
- **Versão:** `1.25.1` (`version/code = 12501`)
- **Arquitetura:** `arm64-v8a` (64 bits)
- **Orientação / Tela:** Horizontal (`Landscape`) + Modo Imersivo (`immersive_mode = true`)
- **Renderizador Mobile:** `gl_compatibility` (`project.godot`)
- **SDK:** `min_sdk = 24` (Android 7.0) | `target_sdk = 36` (Android 16)
- **Permissões mínimas:** somente `VIBRATE` (execução 100% offline; dados em `user://`).

## 3. Comando para Gerar APK de Teste (Assinatura de Depuração)

```powershell
& Godot_v4.8-stable_win64_console.exe --headless --path . --export-debug "Android" "build/android/Android_Cavern_v1.25.1.apk"
```

## 4. Instalação Manual em Smartphone Android

1. Baixe `Android_Cavern_v1.25.1.apk` na Release `v1.25.1` do GitHub.
2. No smartphone Android, habilite **"Instalar apps desconhecidos"** para o navegador ou gerenciador de arquivos.
3. Toque no APK para instalar e abrir em tela cheia horizontal.
4. Ou via cabo USB com Depuração USB ativa:
   ```powershell
   adb install -r build/android/Android_Cavern_v1.25.1.apk
   ```

## 5. Segurança e Pendências para AAB / Google Play Store

- **Segurança:** `.gitignore` bloqueia `*.keystore`, `*.jks`, `*.p12`, `*.pem`, `*.apk`, `*.aab` e `key.properties`. Nunca envie chaves privadas ao GitHub.
- **Pendências futuras para publicação na Play Store:**
  1. Gerar chave privada de produção (Upload Keystore `.jks`/`.keystore`) guardada em local seguro fora do repositório.
  2. Definir o Package ID definitivo (caso deseje alterar `com.rk7tts.cavern`).
  3. Ativar `gradle_build/use_gradle_build=true` (`android_source.zip`) e `gradle_build/export_format=1` (**AAB — Android App Bundle**).
  4. Preparar fichas da Google Play (ícone 512×512, banner 1024×500, capturas de tela, política de privacidade e classificação indicativa).
  5. Testar em smartphone Android físico (toque multidedo, vibração nativa, Gamepad Bluetooth, botão Voltar, suspensão/retomada e salvamento `user://`).
