// main window right pane

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common/widgets/connection_page_title.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/widgets/popup_menu.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flutter_hbb/models/peer_model.dart';

import '../../common.dart';
import '../../common/formatter/id_formatter.dart';
import '../../common/widgets/peer_tab_page.dart';
import '../../common/widgets/autocomplete.dart';
import '../../models/platform_model.dart';
import '../../desktop/widgets/material_mod_popup_menu.dart' as mod_menu;

class OnlineStatusWidget extends StatefulWidget {
  const OnlineStatusWidget({Key? key, this.onSvcStatusChanged})
      : super(key: key);

  final VoidCallback? onSvcStatusChanged;

  @override
  State<OnlineStatusWidget> createState() => _OnlineStatusWidgetState();
}

/// State for the connection page.
class _OnlineStatusWidgetState extends State<OnlineStatusWidget> {
  final _svcStopped = Get.find<RxBool>(tag: 'stop-service');
  final _svcIsUsingPublicServer = true.obs;
  Timer? _updateTimer;

  double get em => 13.0;
  double? get height => bind.isIncomingOnly() ? null : 42.0;

  @override
  void initState() {
    super.initState();
    _updateTimer = periodic_immediate(Duration(seconds: 1), () async {
      updateStatus();
    });
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isIncomingOnly = bind.isIncomingOnly();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    startServiceWidget() => Offstage(
          offstage: !_svcStopped.value,
          child: InkWell(
                  onTap: () async {
                    await start_service(true);
                  },
                  child: Text(translate("Start service"),
                      style: TextStyle(
                          color: isDark
                              ? MyTheme.cyanGlow
                              : const Color(0xFF0284C7),
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                          fontSize: em)))
              .marginOnly(left: em),
        );

    basicWidget() {
      final isReady = !_svcStopped.value &&
          stateGlobal.svcStatus.value == SvcStatus.ready;
      final isWarn = _svcStopped.value ||
          stateGlobal.svcStatus.value == SvcStatus.connecting;
      final dotColor = isWarn
          ? kColorWarn
          : (isReady
              ? MyTheme.emeraldOnline
              : const Color(0xFFEF4444));
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            height: 9,
            width: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
              boxShadow: [
                BoxShadow(
                  color: dotColor.withOpacity(0.55),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ],
            ),
          ).marginOnly(left: 16, right: 10),
          Container(
            width: isIncomingOnly ? 226 : null,
            child: _buildConnStatusMsg(),
          ),
          if (!isIncomingOnly) startServiceWidget(),
          if (!isIncomingOnly) const Spacer(),
          if (!isIncomingOnly)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: (isDark ? MyTheme.cyanGlow : const Color(0xFF0284C7))
                    .withOpacity(0.10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: (isDark ? MyTheme.cyanGlow : const Color(0xFF0284C7))
                      .withOpacity(0.22),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 13,
                    color: isDark ? MyTheme.cyanGlow : const Color(0xFF0284C7),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'PC Store Secure Relay',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    return Container(
      height: height,
      color: isDark ? const Color(0xFF090E1B) : const Color(0xFFF0F5FC),
      child: Obx(() => isIncomingOnly
          ? Column(
              children: [
                basicWidget(),
                Align(
                        child: startServiceWidget(),
                        alignment: Alignment.centerLeft)
                    .marginOnly(top: 2.0, left: 22.0),
              ],
            )
          : basicWidget()),
    ).paddingOnly(right: isIncomingOnly ? 8 : 0);
  }

  _buildConnStatusMsg() {
    widget.onSvcStatusChanged?.call();
    return Text(
      _svcStopped.value
          ? translate("Service is not running")
          : stateGlobal.svcStatus.value == SvcStatus.connecting
              ? translate("connecting_status")
              : stateGlobal.svcStatus.value == SvcStatus.notReady
                  ? translate("not_ready_status")
                  : translate('Ready'),
      style: TextStyle(fontSize: em),
    );
  }

  updateStatus() async {
    final status =
        jsonDecode(await bind.mainGetConnectStatus()) as Map<String, dynamic>;
    final statusNum = status['status_num'] as int;
    if (statusNum == 0) {
      stateGlobal.svcStatus.value = SvcStatus.connecting;
    } else if (statusNum == -1) {
      stateGlobal.svcStatus.value = SvcStatus.notReady;
    } else if (statusNum == 1) {
      stateGlobal.svcStatus.value = SvcStatus.ready;
    } else {
      stateGlobal.svcStatus.value = SvcStatus.notReady;
    }
    _svcIsUsingPublicServer.value = await bind.mainIsUsingPublicServer();
    try {
      stateGlobal.videoConnCount.value = status['video_conn_count'] as int;
    } catch (_) {}
  }
}

/// Connection page for connecting to a remote peer.
class ConnectionPage extends StatefulWidget {
  const ConnectionPage({Key? key}) : super(key: key);

  @override
  State<ConnectionPage> createState() => _ConnectionPageState();
}

/// State for the connection page.
class _ConnectionPageState extends State<ConnectionPage>
    with SingleTickerProviderStateMixin, WindowListener {
  /// Controller for the id input bar.
  final _idController = IDTextEditingController();

  final RxBool _idInputFocused = false.obs;
  final FocusNode _idFocusNode = FocusNode();
  final TextEditingController _idEditingController = TextEditingController();

  String selectedConnectionType = 'Connect';

  bool isWindowMinimized = false;

  final AllPeersLoader _allPeersLoader = AllPeersLoader();

  // https://github.com/flutter/flutter/issues/157244
  Iterable<Peer> _autocompleteOpts = [];

  final _menuOpen = false.obs;

  @override
  void initState() {
    super.initState();
    _allPeersLoader.init(setState);
    _idFocusNode.addListener(onFocusChanged);
    if (_idController.text.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final lastRemoteId = await bind.mainGetLastRemoteId();
        if (lastRemoteId != _idController.id) {
          setState(() {
            _idController.id = lastRemoteId;
          });
        }
      });
    }
    Get.put<TextEditingController>(_idEditingController);
    Get.put<IDTextEditingController>(_idController);
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    _idController.dispose();
    windowManager.removeListener(this);
    _allPeersLoader.clear();
    _idFocusNode.removeListener(onFocusChanged);
    _idFocusNode.dispose();
    _idEditingController.dispose();
    if (Get.isRegistered<IDTextEditingController>()) {
      Get.delete<IDTextEditingController>();
    }
    if (Get.isRegistered<TextEditingController>()) {
      Get.delete<TextEditingController>();
    }
    super.dispose();
  }

  @override
  void onWindowEvent(String eventName) {
    super.onWindowEvent(eventName);
    if (eventName == 'minimize') {
      isWindowMinimized = true;
    } else if (eventName == 'maximize' || eventName == 'restore') {
      if (isWindowMinimized && isWindows) {
        // windows can't update when minimized.
        Get.forceAppUpdate();
      }
      isWindowMinimized = false;
    }
  }

  @override
  void onWindowEnterFullScreen() {
    // Remove edge border by setting the value to zero.
    stateGlobal.resizeEdgeSize.value = 0;
  }

  @override
  void onWindowLeaveFullScreen() {
    // Restore edge border to default edge size.
    stateGlobal.resizeEdgeSize.value = stateGlobal.isMaximized.isTrue
        ? kMaximizeEdgeSize
        : windowResizeEdgeSize;
  }

  @override
  void onWindowClose() {
    super.onWindowClose();
    bind.mainOnMainWindowClose();
  }

  void onFocusChanged() {
    _idInputFocused.value = _idFocusNode.hasFocus;
    if (_idFocusNode.hasFocus) {
      if (_allPeersLoader.needLoad) {
        _allPeersLoader.getAllPeers();
      }

      final textLength = _idEditingController.value.text.length;
      // Select all to facilitate removing text, just following the behavior of address input of chrome.
      _idEditingController.selection =
          TextSelection(baseOffset: 0, extentOffset: textLength);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOutgoingOnly = bind.isOutgoingOnly();
    return Column(
      children: [
        Expanded(
            child: Column(
          children: [
            Row(
              children: [
                Flexible(child: _buildRemoteIDTextField(context)),
              ],
            ).marginOnly(top: 22),
            SizedBox(height: 12),
            Divider().paddingOnly(right: 12),
            Expanded(child: PeerTabPage()),
          ],
        ).paddingOnly(left: 12.0)),
        if (!isOutgoingOnly) const Divider(height: 1),
        if (!isOutgoingOnly) OnlineStatusWidget()
      ],
    );
  }

  /// Callback for the connect button.
  /// Connects to the selected peer.
  void onConnect(
      {bool isFileTransfer = false,
      bool isViewCamera = false,
      bool isTerminal = false,
      bool isTcpTunneling = false}) {
    var id = _idController.id;
    connect(context, id,
        isFileTransfer: isFileTransfer,
        isViewCamera: isViewCamera,
        isTerminal: isTerminal,
        isTcpTunneling: isTcpTunneling);
  }

  MenuEntrySubMenu<String> _requestApprovalMenu(BuildContext context) {
    MenuEntryButton<String> action(String title,
            {bool isFileTransfer = false,
            bool isViewCamera = false,
            bool isTerminal = false,
            bool isTcpTunneling = false}) =>
        MenuEntryButton<String>(
          childBuilder: (style) => Text(translate(title), style: style),
          proc: () => connect(context, _idController.id,
              loginMethod: 'request-approval',
              isFileTransfer: isFileTransfer,
              isViewCamera: isViewCamera,
              isTerminal: isTerminal,
              isTcpTunneling: isTcpTunneling),
          padding: EdgeInsets.symmetric(horizontal: kDesktopMenuPadding.left),
          dismissOnClicked: true,
        );

    return MenuEntrySubMenu<String>(
      text: translate('Request approval'),
      dismissParentOnCanceled: true,
      padding: EdgeInsets.symmetric(horizontal: kDesktopMenuPadding.left),
      arrowScale: MenuConfig.iconScale,
      entries: [
        action('Connect'),
        action('Transfer file', isFileTransfer: true),
        if (!isViewCameraMenuHidden()) action('View camera', isViewCamera: true),
        if (!isTerminalMenuHidden())
          action('${translate('Terminal')} (beta)', isTerminal: true),
        if (isDesktop && !isTcpTunnelingMenuHidden())
          action('TCP tunneling', isTcpTunneling: true),
      ],
    );
  }

  /// UI for the remote ID TextField.
  /// Search for a peer.
  Widget _buildRemoteIDTextField(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? MyTheme.cyanGlow : const Color(0xFF0284C7);
    var w = Obx(() => AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 620,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF10192E), const Color(0xFF0B1222)]
              : [Colors.white, const Color(0xFFF8FAFE)],
        ),
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        border: Border.all(
          color: _idInputFocused.value
              ? accentColor.withOpacity(0.75)
              : (isDark ? MyTheme.obsidianBorder : const Color(0xFFDCE4F0)),
          width: _idInputFocused.value ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: _idInputFocused.value
                ? accentColor.withOpacity(isDark ? 0.16 : 0.12)
                : Colors.black.withOpacity(isDark ? 0.24 : 0.04),
            blurRadius: _idInputFocused.value ? 22 : 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: getConnectionPageTitle(context, false)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: MyTheme.indigoPulse.withOpacity(isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color:
                        MyTheme.indigoPulse.withOpacity(isDark ? 0.35 : 0.22),
                  ),
                ),
                child: Text(
                  'E2E ENCRYPTED',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: isDark
                        ? const Color(0xFFA5B4FC)
                        : const Color(0xFF4F46E5),
                  ),
                ),
              ),
            ],
          ).marginOnly(bottom: 14),
          Row(
            children: [
              Expanded(
                  child: RawAutocomplete<Peer>(
                optionsBuilder: (TextEditingValue textEditingValue) {
                  if (textEditingValue.text == '') {
                    _autocompleteOpts = const Iterable<Peer>.empty();
                  } else if (_allPeersLoader.peers.isEmpty &&
                      !_allPeersLoader.isPeersLoaded) {
                    Peer emptyPeer = Peer(
                      id: '',
                      username: '',
                      hostname: '',
                      alias: '',
                      platform: '',
                      tags: [],
                      hash: '',
                      password: '',
                      forceAlwaysRelay: false,
                      rdpPort: '',
                      rdpUsername: '',
                      loginName: '',
                      device_group_name: '',
                      note: '',
                    );
                    _autocompleteOpts = [emptyPeer];
                  } else {
                    String textWithoutSpaces =
                        textEditingValue.text.replaceAll(" ", "");
                    if (int.tryParse(textWithoutSpaces) != null) {
                      textEditingValue = TextEditingValue(
                        text: textWithoutSpaces,
                        selection: textEditingValue.selection,
                      );
                    }
                    String textToFind = textEditingValue.text.toLowerCase();
                    _autocompleteOpts = _allPeersLoader.peers
                        .where((peer) =>
                            peer.id.toLowerCase().contains(textToFind) ||
                            peer.username
                                .toLowerCase()
                                .contains(textToFind) ||
                            peer.hostname
                                .toLowerCase()
                                .contains(textToFind) ||
                            peer.alias.toLowerCase().contains(textToFind))
                        .toList();
                    _allPeersLoader.queryOnlines(_autocompleteOpts);
                  }
                  return _autocompleteOpts;
                },
                focusNode: _idFocusNode,
                textEditingController: _idEditingController,
                fieldViewBuilder: (
                  BuildContext context,
                  TextEditingController fieldTextEditingController,
                  FocusNode fieldFocusNode,
                  VoidCallback onFieldSubmitted,
                ) {
                  updateTextAndPreserveSelection(
                      fieldTextEditingController, _idController.text);
                  return Obx(() => TextField(
                        autocorrect: false,
                        enableSuggestions: false,
                        keyboardType: TextInputType.visiblePassword,
                        focusNode: fieldFocusNode,
                        style: TextStyle(
                          fontFamily: 'WorkSans',
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                          height: 1.3,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        cursorColor: accentColor,
                        decoration: InputDecoration(
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF070C17)
                                : const Color(0xFFF1F5FB),
                            prefixIcon: Icon(
                              Icons.desktop_windows_rounded,
                              size: 19,
                              color: _idInputFocused.value
                                  ? accentColor
                                  : (isDark
                                      ? const Color(0xFF64748B)
                                      : const Color(0xFF94A3B8)),
                            ),
                            counterText: '',
                            hintText: _idInputFocused.value
                                ? null
                                : translate('Enter Remote ID'),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12)),
                        controller: fieldTextEditingController,
                        inputFormatters: [IDTextInputFormatter()],
                        onChanged: (v) {
                          _idController.id = v;
                        },
                        onSubmitted: (_) {
                          onConnect();
                        },
                      ).workaroundFreezeLinuxMint());
                },
                onSelected: (option) {
                  setState(() {
                    _idController.id = option.id;
                    FocusScope.of(context).unfocus();
                  });
                },
                optionsViewBuilder: (BuildContext context,
                    AutocompleteOnSelected<Peer> onSelected,
                    Iterable<Peer> options) {
                  options = _autocompleteOpts;
                  double maxHeight = options.length * 50;
                  if (options.length == 1) {
                    maxHeight = 52;
                  } else if (options.length == 3) {
                    maxHeight = 146;
                  } else if (options.length == 4) {
                    maxHeight = 193;
                  }
                  maxHeight = maxHeight.clamp(0, 200);

                  return Align(
                    alignment: Alignment.topLeft,
                    child: Container(
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.35),
                              blurRadius: 14,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Material(
                              color: Theme.of(context).dialogBackgroundColor,
                              elevation: 4,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight: maxHeight,
                                  maxWidth: 380,
                                ),
                                child: _allPeersLoader.peers.isEmpty &&
                                        !_allPeersLoader.isPeersLoaded
                                    ? Container(
                                        height: 80,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ))
                                    : Padding(
                                        padding:
                                            const EdgeInsets.only(top: 5),
                                        child: ListView(
                                          children: options
                                              .map((peer) =>
                                                  AutocompletePeerTile(
                                                      onSelect: () =>
                                                          onSelected(peer),
                                                      peer: peer))
                                              .toList(),
                                        ),
                                      ),
                              ),
                            ))),
                  );
                },
              )),
              const SizedBox(width: 10),
              Container(
                height: 44.0,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0EA5E9), Color(0xFF4F46E5)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0EA5E9).withOpacity(0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    onConnect();
                  },
                  icon: const Icon(Icons.bolt_rounded, size: 18),
                  label: Text(
                    translate("Connect"),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 44.0,
                width: 40.0,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F192E)
                      : const Color(0xFFF1F5FB),
                  border: Border.all(
                      color: isDark
                          ? MyTheme.obsidianBorder
                          : const Color(0xFFDCE4F0)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: StatefulBuilder(
                    builder: (context, setState) {
                      var offset = Offset(0, 0);
                      return Obx(() => InkWell(
                            borderRadius: BorderRadius.circular(12),
                            child: _menuOpen.value
                                ? Transform.rotate(
                                    angle: pi,
                                    child: Icon(IconFont.more, size: 14),
                                  )
                                : Icon(IconFont.more, size: 14),
                            onTapDown: (e) {
                              offset = e.globalPosition;
                            },
                            onTap: () async {
                              _menuOpen.value = true;
                              final x = offset.dx;
                              final y = offset.dy;
                              await mod_menu
                                  .showMenu(
                                context: context,
                                position: RelativeRect.fromLTRB(x, y, x, y),
                                items: [
                                  (
                                    'Transfer file',
                                    () => onConnect(isFileTransfer: true)
                                  ),
                                  if (!isViewCameraMenuHidden())
                                    (
                                      'View camera',
                                      () => onConnect(isViewCamera: true)
                                    ),
                                  if (!isTerminalMenuHidden())
                                    (
                                      '${translate('Terminal')} (beta)',
                                      () => onConnect(isTerminal: true)
                                    ),
                                  if (isDesktop && !isTcpTunnelingMenuHidden())
                                    (
                                      'TCP tunneling',
                                      () => onConnect(isTcpTunneling: true)
                                    ),
                                ]
                                    .map<MenuEntryBase<String>>(
                                        (e) => MenuEntryButton<String>(
                                          childBuilder: (TextStyle? style) =>
                                              Text(
                                            translate(e.$1),
                                            style: style,
                                          ),
                                          proc: () => e.$2(),
                                          padding: EdgeInsets.symmetric(
                                              horizontal:
                                                  kDesktopMenuPadding.left),
                                          dismissOnClicked: true,
                                        ))
                                    .followedBy([
                                      MenuEntryDivider<String>(),
                                      _requestApprovalMenu(context),
                                    ])
                                    .map((e) => e.build(
                                        context,
                                        const MenuConfig(
                                            commonColor: CustomPopupMenuTheme
                                                .commonColor,
                                            height:
                                                CustomPopupMenuTheme.height,
                                            dividerHeight:
                                                CustomPopupMenuTheme
                                                    .dividerHeight)))
                                    .expand((i) => i)
                                    .toList(),
                                elevation: 8,
                              )
                                  .then((_) {
                                _menuOpen.value = false;
                              });
                            },
                          ));
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ));
    return Container(
        constraints: const BoxConstraints(maxWidth: 740),
        margin: const EdgeInsets.only(right: 12),
        child: w);
  }
}
