# Android Cavern — Guia de Build Android (`v1.25.2`)

Guia operacional para compilar, validar, atualizar e preparar o **Android Cavern** para distribuição Android (**APK de teste** e **AAB de produção** na Google Play Store) com **Godot Engine 4.8**, preservando a versão Web e todos os sistemas do projeto.

---

## 1. Requisitos de Ambiente

- **Godot Engine:** `4.8-stable` + templates Android (`android_debug.apk`, `android_release.apk`, e `android_source.zip` quando usar Gradle/AAB) em `%APPDATA%\Godot\export_templates\4.8.stable\`.
- **Java JDK:** JBR do Android Studio (`C:\Program Files\Android\Android Studio\jbr`, com `java` e `keytool`).
- **Android SDK (`%LOCALAPPDATA%\Android\Sdk`):**
  - `platform-tools` (`adb`)
  - `build-tools;36.1.0` (`apksigner`, `aapt2`, `zipalign`)
  - `platforms;android-36` (API de destino `36` / Android 16)
- **Keystore de Depuração (local, fora do Git):** `%USERPROFILE%\.android\debug.keystore` (`user=androiddebugkey`, `pass=android`).

---

## 2. Preset Android Atual (`export_presets.cfg`)

- **Aplicativo:** `Android Cavern`
- **Identificador (provisório):** `com.rk7tts.cavern`
- **Versão:** `1.25.2` (`version/code = 12502`, atualização direta sobre `v1.25.1` mantendo mesma `debug.keystore` e `com.rk7tts.cavern`)
- **Ícones (`pastas/ui/icons/`):** `icon_classic_192.png` (`192×192`), `icon_adaptive_fg_432.png` (`432×432`), `icon_adaptive_bg_432.png` (`432×432`), `icon_monochrome_432.png` (`432×432`) e `icon_playstore_512.png` (`512×512`).
- **Arquitetura:** `arm64-v8a` (64 bits)
- **Orientação e Tela:** Horizontal (`window/handheld/orientation=0`) + Tela cheia imersiva (`screen/immersive_mode=true`)
- **Renderizador Mobile:** `gl_compatibility` (`project.godot`) + compressão `textures/vram_compression/import_etc2_astc=true`
- **SDK:** `minSdkVersion = 24` (Android 7.0) | `targetSdkVersion = 36` (Android 16)
- **Permissões mínimas:** apenas `android.permission.VIBRATE` (execução 100% offline; dados em `user://`).

---

## 3. Comandos para Futuras Versões do APK

### Exportar APK de teste (assinatura de depuração)
```powershell
$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
& Godot_v4.8-stable_win64_console.exe --headless --path . --export-debug "Android" "build/android/Android_Cavern_v<VERSAO>.apk"
```

### Validar APK (assinatura, manifesto, 16 KB e SHA-256)
```powershell
$sdk = "$env:LOCALAPPDATA\Android\Sdk"
$apk = "build/android/Android_Cavern_v<VERSAO>.apk"
& "$sdk\build-tools\36.1.0\aapt2.exe" dump badging $apk
& "$sdk\build-tools\36.1.0\apksigner.bat" verify --verbose $apk
& "$sdk\build-tools\36.1.0\zipalign.exe" -c -P 16 -v 4 $apk
(Get-FileHash $apk -Algorithm SHA256).Hash.ToLower()
```

### Instalar via ADB (quando houver smartphone/emulador conectado)
```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r "build/android/Android_Cavern_v<VERSAO>.apk"
```

---

## 4. Procedimento para Exportação AAB (Google Play)

1. Extrair `templates/android_source.zip` da Godot 4.8 no projeto (via **Projeto → Instalar Template de Compilação Android** na Godot 4.8, gerando a pasta `android/build/`).
2. No preset `Android` (`export_presets.cfg`):
   - Ativar `gradle_build/use_gradle_build=true`
   - Definir `gradle_build/export_format=1` (**AAB — Android App Bundle**)
   - Confirmar `gradle_build/min_sdk="24"` e `gradle_build/target_sdk="36"`
   - Confirmar `architectures/arm64-v8a=true`
3. Configurar a **Upload Keystore** de produção nas opções `keystore/release`, `keystore/release_user` e `keystore/release_password` (ou via variáveis de ambiente, **nunca** salvando senhas ou `.jks`/`.keystore` no repositório).
4. Exportar o bundle de produção:
   ```powershell
   & Godot_v4.8-stable_win64_console.exe --headless --path . --export-release "Android" "build/android/Android_Cavern_v<VERSAO>.aab"
   ```

---

## 5. Requisitos de Assinatura de Produção e Segurança

- **Nunca gerar ou commitar chaves de produção no Git.** O `.gitignore` bloqueia `*.keystore`, `*.jks`, `*.p12`, `*.pem`, `*.apk`, `*.aab`, `key.properties` e `keystore.properties`.
- **Armazenamento seguro antes de criar a Upload Keystore:** definir previamente cofre criptografado + backup offline (perder a chave impede atualizar o app caso o Play App Signing não esteja configurado).
- **Play App Signing (Google Play):** recomendado habilitar para que o Google gerencie a chave de distribuição e o desenvolvedor assine os uploads com a *Upload Key*.
- Comando de referência (executar **somente** após definir armazenamento seguro):
  ```powershell
  keytool -genkeypair -v -keystore <CAMINHO_SEGURO>/android_cavern_upload.jks -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias android_cavern_upload
  ```

---

## 6. Pendências para Publicação na Google Play Store

1. **Conta Google Play Console** ativa e verificada.
2. **Definição do Package ID final** (confirmar `com.rk7tts.cavern` ou escolher definitivo antes do 1º upload — não pode ser alterado depois).
3. **Upload Keystore de produção** gerada e salva em cofre seguro fora do Git.
4. **Build AAB (`export_format=1`)** com Gradle Build ativado e assinatura de release.
5. **Validação em smartphone Android físico:** toque multidedo, vibração nativa, controle Bluetooth, botão Voltar, suspensão/retomada, áudio, desempenho e salvamento `user://`.
6. **Recursos da ficha da loja:** ícone `512×512`, banner `1024×500`, capturas de tela reais em celular horizontal, política de privacidade (informando armazenamento apenas local/offline), declaração de Segurança de Dados e questionário de classificação indicativa (IARC).
7. **Teste Fechado / Interno na Play Console** (requisito Google Play para contas pessoais novas).

---

## 7. Procedimento de Atualização Preservando os Dados Salvos

O Android preserva automaticamente os arquivos locais em `user://` (`player_profile.json`, `save_progress.json`, `settings.json`, `exploration_state.json` e `local_ranking.json`) entre atualizações **desde que todas as regras abaixo sejam mantidas**:

1. **Mesmo `package/unique_name`** (`com.rk7tts.cavern` ou ID definitivo escolhido).
2. **Mesma chave de assinatura** (não é possível instalar atualização assinada com keystore diferente sem desinstalar — o que apagaria `user://`).
3. **`version/code` estritamente crescente** a cada release (ex.: `12501` → `12502` → `12600`).
4. **Compatibilidade de schema JSON:** manter leitura retrocompatível em `ProgressManager.load_profile()` / `load_progress()` / `GameSettings.load_audio_settings()` (chaves novas sempre com valor padrão seguro, preservando `coin_wallet`, `owned_skins`, `owned_mascots`, `selected_skin_id`, `selected_mascot_id`, conquistas e recordes).
5. Manter `user_data_backup/allow=true` para compatibilidade com backup nativo do Android.

---

## 8. Procedimento do Menu Secreto de Autorização do Desenvolvedor (RK7 TTS)

O jogo inclui um menu secreto discreto na tela de **Créditos** para conceder uma única vez **`+5.000 moedas`** na carteira permanente, validado **100% offline** por assinatura criptográfica **RSA-2048 + SHA-256** (`Scripts/dev_authorization.gd`).

### Arquitetura de Segurança
- **No repositório Git, APK e build Web:** existe **somente a chave pública RSA-2048** (`DevAuthorization.PUBLIC_KEY_PEM`). Não existe senha universal nem chave privada no código distribuído.
- **Fora do repositório (máquina local do desenvolvedor):** a chave privada (`dev_auth_private.pem`) e os emissores (`issue_dev_token.gd` / `issue_dev_token.bat` / `issue_dev_token.ps1`) ficam estritamente fora do Git (ex.: `../android_cavern_dev_keys_PRIVATE/`).

### Como Emitir e Resgatar um Código Assinado
1. No jogo, abra **CRÉDITOS** e toque/clique **7 vezes consecutivas** na versão (`VERSÃO: v1.25.2`) no canto superior direito.
2. No modal **AUTORIZAÇÃO DO DESENVOLVEDOR**, toque em **COPIAR ID** para copiar o `player_id` (UUID único daquele perfil).
3. Na máquina local do desenvolvedor (onde está a chave privada fora do Git), emita o código vinculado àquele `player_id`:
   ```cmd
   issue_dev_token.bat <player_id_copiado>
   ```
   Formato emitido: `ACDEV1.5000.<nonce>.<assinatura_rsa2048_base64url>`
4. No jogo, toque em **COLAR** e depois em **VALIDAR E RESGATAR**.
   - Se a assinatura RSA-2048 conferir com o `player_id` local e o perfil ainda não tiver resgatado, **+5.000 moedas** são adicionadas diretamente à carteira permanente (`coin_wallet`) e `dev_grant_redeemed = true` é persistido em `user://player_profile.json` (e Web `localStorage`).
   - Códigos inválidos, adulterados, gerados para outro `player_id` ou reutilizados são rejeitados.

### Limitação Honesta de Ambiente Offline
Como o jogo é 100% offline sem backend de validação, a assinatura RSA-2048 impede que qualquer pessoa descubra uma senha universal no código-fonte ou forje códigos válidos para terceiros, mas **não pode impedir** que um usuário com acesso root/desktop edite manualmente o arquivo local `user://player_profile.json`.
