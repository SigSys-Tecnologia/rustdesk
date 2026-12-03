import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/desktop/widgets/install_directory_confirmation.dart';
import 'package:flutter_hbb/desktop/widgets/tabbar_widget.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:path/path.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:window_manager/window_manager.dart';

class InstallPage extends StatefulWidget {
  const InstallPage({Key? key}) : super(key: key);

  @override
  State<InstallPage> createState() => _InstallPageState();
}

class _InstallPageState extends State<InstallPage> {
  final tabController = DesktopTabController(tabType: DesktopTabType.main);

  _InstallPageState() {
    Get.put<DesktopTabController>(tabController);
    const label = "install";
    tabController.add(TabInfo(
        key: label,
        label: label,
        closable: false,
        page: _InstallPageBody(
          key: const ValueKey(label),
        )));
  }

  @override
  void dispose() {
    super.dispose();
    Get.delete<DesktopTabController>();
  }

  @override
  Widget build(BuildContext context) {
    return DragToResizeArea(
      resizeEdgeSize: stateGlobal.resizeEdgeSize.value,
      enableResizeEdges: windowManagerEnableResizeEdges,
      child: Container(
        child: Scaffold(
            backgroundColor: Theme.of(context).colorScheme.background,
            body: DesktopTab(controller: tabController)),
      ),
    );
  }
}

class _InstallPageBody extends StatefulWidget {
  const _InstallPageBody({Key? key}) : super(key: key);

  @override
  State<_InstallPageBody> createState() => _InstallPageBodyState();
}

class _InstallPageBodyState extends State<_InstallPageBody>
    with WindowListener {
  static const _printerStatusTimeout = Duration(seconds: 5);

  late final TextEditingController controller;
  final RxBool startmenu = true.obs;
  final RxBool desktopicon = true.obs;
  final RxBool printer = false.obs;
  final RxBool showProgress = false.obs;
  final RxBool btnEnabled = true.obs;
  final RxBool cancelEnabled = true.obs;

  // todo move to theme.
  final buttonStyle = OutlinedButton.styleFrom(
    textStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.normal),
    padding: EdgeInsets.symmetric(vertical: 15, horizontal: 12),
  );

  _InstallPageBodyState() {
    controller = TextEditingController(text: bind.installInstallPath());
    final installOptions = jsonDecode(bind.installInstallOptions());
    startmenu.value = installOptions['STARTMENUSHORTCUTS'] != '0';
    desktopicon.value = installOptions['DESKTOPSHORTCUTS'] != '0';
    printer.value = installOptions['PRINTER'] == '1';
  }

  Future<void> _loadPrinterStatus() async {
    btnEnabled.value = false;
    showProgress.value = true;
    try {
      final status = await bind
          .mainGetCommon(key: 'is-printer-installed')
          .timeout(_printerStatusTimeout);
      printer.value = status == 'true';
      if (status != 'true' && status != 'false') {
        debugPrint('Failed to check printer installation status: $status');
      }
    } catch (e) {
      printer.value = false;
      debugPrint('Failed to check printer installation status: $e');
    } finally {
      showProgress.value = false;
      btnEnabled.value = true;
    }
  }

  @override
  void initState() {
    windowManager.addListener(this);
    super.initState();
    if (printer.value) {
      _loadPrinterStatus();
    }
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowClose() {
    gFFI.close();
    super.onWindowClose();
    windowManager.setPreventClose(false);
    windowManager.close();
  }

  InkWell Option(RxBool option, {String label = ''}) {
    return InkWell(
      // todo mouseCursor: "SystemMouseCursors.forbidden" or no cursor on btnEnabled == false
      borderRadius: BorderRadius.circular(6),
      onTap: () => btnEnabled.value ? option.value = !option.value : null,
      child: Row(
        children: [
          Obx(
            () => Checkbox(
              visualDensity: VisualDensity(horizontal: -4, vertical: -4),
              value: option.value,
              onChanged: (v) =>
                  btnEnabled.value ? option.value = !option.value : null,
            ).marginOnly(right: 8),
          ),
          Expanded(
            child: Text(translate(label)),
          ),
        ],
      ),
    );
  }

  // 03/12/2026 (Acesso SigSys): tela de instalacao no padrao SigSys, compacta e com a marca
  // (Daniel: "apresentacao premium compacta e muito profissional"). So o visual mudou: os
  // mesmos campos e as mesmas acoes da tela original (install, selectInstallPath).
  static const _azul = Color(0xFF003EF2);
  static const _azulEscuro = Color(0xFF0A1F6B);

  Widget _painelDaMarca() {
    Widget item(IconData icone, String texto) => Row(children: [
          Icon(icone, size: 15, color: Colors.white.withOpacity(0.9)),
          const SizedBox(width: 8),
          Expanded(
              child: Text(texto,
                  style: TextStyle(
                      fontSize: 12, color: Colors.white.withOpacity(0.92)))),
        ]).marginOnly(bottom: 9);
    return Container(
      width: 250,
      padding: const EdgeInsets.fromLTRB(24, 26, 22, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_azul, _azulEscuro],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 4))
              ],
            ),
            child: Image.asset('assets/sigsys_marca.png',
                width: 58,
                height: 58,
                errorBuilder: (c, e, s) => const SizedBox(width: 58, height: 58)),
          ),
          const SizedBox(height: 18),
          const Text('Acesso SigSys',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3)),
          const SizedBox(height: 4),
          Text('Suporte remoto da SigSys Tecnologia',
              style: TextStyle(
                  fontSize: 12, color: Colors.white.withOpacity(0.8))),
          const SizedBox(height: 22),
          item(Icons.verified_user_outlined, 'Conexão protegida, ponta a ponta'),
          item(Icons.dns_outlined, 'Central própria da SigSys'),
          item(Icons.key_outlined, 'Só entra quem tiver a sua senha'),
          const Spacer(),
          Text('© ${DateTime.now().year} SigSys Tecnologia em Sistemas',
              style: TextStyle(
                  fontSize: 10, color: Colors.white.withOpacity(0.65))),
        ],
      ),
    );
  }

  Widget _opcao(RxBool option, String label) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => btnEnabled.value ? option.value = !option.value : null,
      child: Row(children: [
        Obx(() => Checkbox(
              visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              activeColor: _azul,
              value: option.value,
              onChanged: (v) =>
                  btnEnabled.value ? option.value = !option.value : null,
            ).marginOnly(right: 8)),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
      ]).paddingSymmetric(vertical: 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkTheme = MyTheme.currentThemeMode() == ThemeMode.dark;
    final suave = isDarkTheme ? Colors.white60 : const Color(0xFF5D6A7A);
    final borda = isDarkTheme ? Colors.white24 : const Color(0xFFE4E9F0);
    final botao = OutlinedButton.styleFrom(
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
    return Scaffold(
      backgroundColor: null,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _painelDaMarca(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Instalar neste computador',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                      'Instalado, o número deste computador fica sempre o mesmo.',
                      style: TextStyle(fontSize: 12, color: suave)),
                  const SizedBox(height: 18),
                  Text('PASTA',
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: suave)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        readOnly: true,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 11),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ).workaroundFreezeLinuxMint(),
                    ),
                    const SizedBox(width: 8),
                    Obx(() => OutlinedButton.icon(
                          icon: const Icon(Icons.folder_outlined, size: 15),
                          onPressed:
                              btnEnabled.value ? selectInstallPath : null,
                          style: botao,
                          label: const Text('Alterar'),
                        )),
                  ]),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, child) =>
                        InstallDirectoryWarning(directoryPath: value.text),
                  ),
                  const SizedBox(height: 14),
                  _opcao(desktopicon, 'Criar ícone na Área de Trabalho'),
                  _opcao(startmenu, 'Criar atalho no menu Iniciar'),
                  _opcao(printer, 'Instalar a impressora do Acesso SigSys'),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: borda),
                    ),
                    child: Row(children: [
                      Icon(Icons.info_outline_rounded, size: 18, color: suave),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Wrap(children: [
                          Text('Ao instalar, você concorda com o ',
                              style: TextStyle(fontSize: 11.5, color: suave)),
                          InkWell(
                            hoverColor: Colors.transparent,
                            onTap: () => launchUrlString(
                                'https://github.com/SigSys-Tecnologia/rustdesk'),
                            child: const Text('acordo de licença',
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: _azul,
                                    decoration: TextDecoration.underline)),
                          ),
                          Text('.',
                              style: TextStyle(fontSize: 11.5, color: suave)),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Obx(() => showProgress.value
                      ? const LinearProgressIndicator(color: _azul)
                          .marginOnly(bottom: 12)
                      : const SizedBox(height: 0)),
                  Row(children: [
                    Obx(() => TextButton(
                          onPressed: cancelEnabled.value
                              ? () => windowManager.close()
                              : null,
                          child: Text('Cancelar',
                              style: TextStyle(fontSize: 13, color: suave)),
                        )),
                    const Spacer(),
                    Offstage(
                      offstage: bind.installShowRunWithoutInstall(),
                      child: Obx(() => OutlinedButton(
                            onPressed: btnEnabled.value
                                ? () => bind.installRunWithoutInstall()
                                : null,
                            style: botao,
                            child: const Text('Usar sem instalar'),
                          ).marginOnly(right: 8)),
                    ),
                    Obx(() => ElevatedButton.icon(
                          icon: const Icon(Icons.download_done_rounded,
                              size: 16),
                          label: const Text('Instalar'),
                          onPressed: btnEnabled.value ? install : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _azul,
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600),
                            padding: const EdgeInsets.symmetric(
                                vertical: 13, horizontal: 18),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        )),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> install() async {
    if (!btnEnabled.value) return;
    final installPath = controller.text;
    do_install() {
      btnEnabled.value = false;
      cancelEnabled.value = false;
      showProgress.value = true;
      String args = '';
      if (startmenu.value) args += ' startmenu';
      if (desktopicon.value) args += ' desktopicon';
      if (printer.value) args += ' printer';
      bind.installInstallMe(options: args, path: installPath);
    }

    btnEnabled.value = false;
    try {
      final confirmed =
          await confirmInstallDirectory(this.context, targetPath: installPath);
      if (!mounted || !confirmed) return;
      do_install();
    } finally {
      if (mounted && !showProgress.value) btnEnabled.value = true;
    }
  }

  void selectInstallPath() async {
    String? install_path = await FilePicker.platform
        .getDirectoryPath(initialDirectory: controller.text);
    if (install_path != null) {
      controller.text = join(install_path, await bind.mainGetAppName());
    }
  }
}
