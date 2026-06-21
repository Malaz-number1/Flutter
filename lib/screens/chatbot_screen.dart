import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:malaz_app/models/child_mode.dart';
import 'package:provider/provider.dart';
import '../constants/app_strings.dart';
import '../providers/auth_provider.dart';
import '../providers/chatbot_provider.dart';
import '../widgets/initial_avatar.dart';
import 'chatbot_plus_screen.dart';
import 'home_screen.dart';

class ChatbotScreen extends StatefulWidget {
  final ChildModel child;
  const ChatbotScreen({super.key, required this.child});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen>
    with TickerProviderStateMixin {
  static const Color _referencePurple = Color(0xFF756DC0);
  static const Color _drawerPurple = Color(0xFF8A7DCA);
  static const Color _pageBackground = Color(0xFFF8F8FF);
  static const Color _softBubble = Color(0xFFF6F6FF);
  static const Color _bubbleBorder = Color(0xFFD7D7F5);

  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _chatSearchController = TextEditingController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();
  String? _queuedProviderError;
  String _chatSearchQuery = '';

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _headerController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<Offset> _headerSlideAnimation;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    _headerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _headerSlideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _headerController, curve: Curves.easeOutCubic),
    );

    _headerController.forward();
    Future.delayed(const Duration(milliseconds: 100), () {
      _fadeController.forward();
    });
    Future.delayed(const Duration(milliseconds: 200), () {
      _slideController.forward();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final chatbotProvider =
          Provider.of<ChatbotProvider>(context, listen: false);
      if (chatbotProvider.currentChat == null) {
        chatbotProvider.startNewChat();
      }
      await chatbotProvider.initialize();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _chatSearchController.dispose();
    _scrollController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _headerController.dispose();
    super.dispose();
  }

  double _screenScale(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final widthScale = (screenSize.width / 393).clamp(0.88, 1.0).toDouble();
    final heightScale = (screenSize.height / 852).clamp(0.82, 1.0).toDouble();
    return widthScale < heightScale ? widthScale : heightScale;
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _sendMessage() {
    final chatbotProvider =
        Provider.of<ChatbotProvider>(context, listen: false);
    if (chatbotProvider.isSending) return;

    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    chatbotProvider.sendMessage(text);
    _messageController.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });
  }

  void _handleProviderError(ChatbotProvider chatbotProvider) {
    final errorMessage = chatbotProvider.errorMessage;
    if (errorMessage == null ||
        errorMessage.trim().isEmpty ||
        _queuedProviderError == errorMessage) {
      return;
    }

    _queuedProviderError = errorMessage;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _queuedProviderError = null;
        return;
      }

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );

      if (chatbotProvider.errorMessage == errorMessage) {
        chatbotProvider.clearError();
      }
      _queuedProviderError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: _pageBackground,
      drawer: _buildDrawer(),
      body: Consumer<ChatbotProvider>(
        builder: (context, chatbotProvider, child) {
          _handleProviderError(chatbotProvider);
          return Column(
            children: [
              SlideTransition(
                position: _headerSlideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: _buildHeader(),
                ),
              ),
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: chatbotProvider.currentMessages.isEmpty
                        ? _buildEmptyState()
                        : _buildMessagesList(chatbotProvider),
                  ),
                ),
              ),
              SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: _buildInputArea(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;
    final topPadding = MediaQuery.paddingOf(context).top;
    final user = context.watch<AuthProvider>().user;
    final userName = user?.name ?? '';
    final parentGender = user?.parentGender;

    return Container(
      height: topPadding + scaled(104),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0x12000000),
            blurRadius: scaled(12),
            offset: Offset(0, scaled(3)),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: topPadding + scaled(27),
            child: Row(
              children: [
                _HeaderIconButton(
                  icon: Icons.menu_rounded,
                  scale: scale,
                  onTap: () {
                    _scaffoldKey.currentState?.openDrawer();
                  },
                ),
                SizedBox(width: scaled(8)),
                _HeaderIconButton(
                  icon: Icons.chevron_right_rounded,
                  scale: scale,
                  onTap: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const HomeScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: scaled(14),
            top: topPadding + scaled(23),
            child: InitialAvatar(
              label: userName,
              radius: scaled(26),
              backgroundColor: const Color(0xFF9DA7BE),
              foregroundColor: Colors.white,
              role: AvatarRole.parent,
              parentGender: parentGender,
            ),
          ),
          Positioned(
            right: scaled(76),
            top: topPadding + scaled(23),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: GoogleFonts.cairo(
                    fontSize: scaled(18),
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF342C69),
                  ),
                ),
                SizedBox(height: scaled(6)),
                Text(
                  'متصل الآن',
                  textAlign: TextAlign.right,
                  style: GoogleFonts.cairo(
                    fontSize: scaled(13),
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF79B989),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;
    final screenWidth = MediaQuery.of(context).size.width;
    final drawerWidth =
        (screenWidth * 0.56).clamp(scaled(218), scaled(280)).toDouble();

    return Drawer(
      width: drawerWidth,
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: scaled(1)),
        decoration: BoxDecoration(
          color: _drawerPurple,
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(scaled(8)),
            bottomRight: Radius.circular(scaled(8)),
          ),
        ),
        child: SafeArea(
          child: Consumer<ChatbotProvider>(
            builder: (context, chatbotProvider, child) {
              final visibleChats = _chatSearchQuery.trim().isEmpty
                  ? chatbotProvider.chats
                  : chatbotProvider.chats
                      .where(
                        (chat) => chat.title
                            .toLowerCase()
                            .contains(_chatSearchQuery.trim().toLowerCase()),
                      )
                      .toList();

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  scaled(10),
                  scaled(30),
                  scaled(12),
                  scaled(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: scaled(42),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(scaled(8)),
                      ),
                      child: TextField(
                        controller: _chatSearchController,
                        onChanged: (value) {
                          setState(() {
                            _chatSearchQuery = value;
                          });
                        },
                        textAlign: TextAlign.left,
                        style: GoogleFonts.cairo(
                          color: Colors.black,
                          fontSize: scaled(12),
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search',
                          hintStyle: GoogleFonts.cairo(
                            color: Colors.black,
                            fontSize: scaled(12),
                            fontWeight: FontWeight.w500,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: Colors.black,
                            size: scaled(19),
                          ),
                          prefixIconConstraints: BoxConstraints(
                            minWidth: scaled(34),
                            minHeight: scaled(42),
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: scaled(8),
                            vertical: scaled(8),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: scaled(46)),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(scaled(12)),
                        onTap: () {
                          chatbotProvider.startNewChat();
                          Navigator.pop(context);
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: scaled(4),
                            vertical: scaled(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_outlined,
                                color: Colors.white,
                                size: scaled(18),
                              ),
                              SizedBox(width: scaled(10)),
                              Text(
                                'New Chat',
                                style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontSize: scaled(12),
                                  fontWeight: FontWeight.w500,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: scaled(22)),
                    SizedBox(
                      height: scaled(150),
                      child: visibleChats.isEmpty
                          ? const SizedBox.shrink()
                          : Stack(
                              children: [
                                Positioned(
                                  left: scaled(8),
                                  top: scaled(8),
                                  bottom: scaled(12),
                                  child: CustomPaint(
                                    size: Size(scaled(2), double.infinity),
                                    painter: DashedLinePainter(),
                                  ),
                                ),
                                ListView.separated(
                                  padding: EdgeInsets.only(left: scaled(28)),
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: visibleChats.length,
                                  separatorBuilder: (_, __) =>
                                      SizedBox(height: scaled(22)),
                                  itemBuilder: (context, index) {
                                    final chat = visibleChats[index];
                                    return InkWell(
                                      borderRadius:
                                          BorderRadius.circular(scaled(10)),
                                      onTap: () {
                                        chatbotProvider.selectChat(chat);
                                        Navigator.pop(context);
                                      },
                                      child: Text(
                                        chat.title,
                                        style: GoogleFonts.cairo(
                                          color: Colors.white,
                                          fontSize: scaled(12),
                                          fontWeight: FontWeight.w500,
                                          height: 1.15,
                                        ),
                                        textAlign: TextAlign.left,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                    ),
                    SizedBox(height: scaled(34)),
                    Text(
                      'Premium Membership',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: scaled(19),
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                      textAlign: TextAlign.left,
                    ),
                    SizedBox(height: scaled(16)),
                    Text(
                      AppStrings.chatbotPremiumDescription,
                      style: GoogleFonts.cairo(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: scaled(12.5),
                        fontWeight: FontWeight.w600,
                        height: 1.32,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: scaled(28)),
                    Center(
                      child: SizedBox(
                        width: scaled(82),
                        height: scaled(34),
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ChatbotPlusScreen(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEFFAFE),
                            foregroundColor: _referencePurple,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(scaled(18)),
                            ),
                            elevation: 0,
                            padding: EdgeInsets.zero,
                          ),
                          child: Text(
                            'الترقية',
                            style: GoogleFonts.cairo(
                              color: _referencePurple,
                              fontSize: scaled(13),
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          scaled(18),
          scaled(28),
          scaled(18),
          scaled(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.72,
                ),
                padding: EdgeInsets.fromLTRB(
                  scaled(18),
                  scaled(14),
                  scaled(18),
                  scaled(16),
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8E2F5),
                  borderRadius: BorderRadius.circular(scaled(56)),
                ),
                child: Text(
                  'مرحبًا! أنا هنا لمساعدتك في تربية طفلك، كيف أساعدك اليوم؟',
                  style: GoogleFonts.cairo(
                    fontSize: scaled(15),
                    height: 1.28,
                    fontWeight: FontWeight.w500,
                    color: Colors.black,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagesList(ChatbotProvider chatbotProvider) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });

    final messages = chatbotProvider.currentMessages;
    final showTypingIndicator = chatbotProvider.isSending;

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(
        scaled(8),
        scaled(12),
        scaled(8),
        scaled(18),
      ),
      itemCount: messages.length + (showTypingIndicator ? 1 : 0) + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildDateDivider();
        }

        final messageIndex = index - 1;
        if (showTypingIndicator && messageIndex == messages.length) {
          return _buildTypingIndicatorBubble();
        }

        final message = messages[messageIndex];
        return _buildMessageBubble(message);
      },
    );
  }

  Widget _buildDateDivider() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Padding(
      padding: EdgeInsets.only(bottom: scaled(10)),
      child: Row(
        children: [
          const Expanded(child: Divider(color: Color(0xFFE3E3F5))),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: scaled(10)),
            child: Text(
              'اليوم',
              style: GoogleFonts.cairo(
                color: const Color(0xFFAAA6CE),
                fontSize: scaled(10),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Expanded(child: Divider(color: Color(0xFFE3E3F5))),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Message message) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;
    final isUser = message.isUser;
    final messageBubble = Container(
      margin: EdgeInsets.only(bottom: scaled(14)),
      padding: EdgeInsets.fromLTRB(
        scaled(18),
        scaled(12),
        scaled(18),
        scaled(14),
      ),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.68,
      ),
      decoration: BoxDecoration(
        color: isUser ? const Color(0xFF8A7AC8) : _softBubble,
        borderRadius: BorderRadius.circular(scaled(12)),
        border: Border.all(
          color: isUser ? const Color(0xFF8A7AC8) : _bubbleBorder,
          width: scaled(1),
        ),
      ),
      child: Text(
        message.text,
        style: GoogleFonts.cairo(
          fontSize: scaled(12),
          fontWeight: FontWeight.w500,
          color: isUser ? Colors.white : const Color(0xFF2C2C3A),
          height: 1.45,
        ),
        textAlign: TextAlign.right,
        textDirection: TextDirection.rtl,
      ),
    );

    return Align(
      alignment: isUser ? Alignment.centerLeft : Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: isUser ? TextDirection.ltr : TextDirection.rtl,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: scaled(24),
            height: scaled(24),
            margin: EdgeInsets.only(top: scaled(2)),
            decoration: const BoxDecoration(
              color: _referencePurple,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isUser ? Icons.person_outline_rounded : Icons.smart_toy_outlined,
              color: Colors.white,
              size: scaled(14),
            ),
          ),
          SizedBox(width: scaled(7)),
          messageBubble,
        ],
      ),
    );
  }

  Widget _buildTypingIndicatorBubble() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: EdgeInsets.only(bottom: scaled(14)),
        padding: EdgeInsets.symmetric(
          horizontal: scaled(16),
          vertical: scaled(12),
        ),
        decoration: BoxDecoration(
          color: _softBubble,
          borderRadius: BorderRadius.circular(scaled(34)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            return Container(
              width: scaled(6),
              height: scaled(6),
              margin: EdgeInsets.only(right: index == 2 ? 0 : scaled(4)),
              decoration: const BoxDecoration(
                color: Color(0xFF6B6B6B),
                shape: BoxShape.circle,
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          scaled(0),
          scaled(8),
          scaled(0),
          scaled(8),
        ),
        color: _pageBackground,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSuggestionChips(),
            SizedBox(height: scaled(8)),
            Row(
              children: [
                SizedBox(width: scaled(2)),
                Material(
                  color: _referencePurple,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _sendMessage,
                    child: SizedBox(
                      width: scaled(43),
                      height: scaled(43),
                      child: Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: scaled(20),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: scaled(8)),
                Expanded(
                  child: Container(
                    constraints: BoxConstraints(minHeight: scaled(43)),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F2FD),
                      borderRadius: BorderRadius.circular(scaled(24)),
                      border: Border.all(
                        color: const Color(0xFFDADDF5),
                        width: scaled(1),
                      ),
                    ),
                    child: TextField(
                      controller: _messageController,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      maxLines: null,
                      style: GoogleFonts.cairo(
                        fontSize: scaled(12),
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF4A4A4A),
                      ),
                      decoration: InputDecoration(
                        hintText: '${AppStrings.chatbotTypeMessage}\u200F',
                        hintStyle: GoogleFonts.cairo(
                          fontSize: scaled(12),
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF9A9AB2),
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.fromLTRB(
                          scaled(12),
                          scaled(10),
                          scaled(16),
                          scaled(9),
                        ),
                        prefixIcon: Icon(
                          Icons.attach_file_rounded,
                          color: const Color(0xFF8E87CC),
                          size: scaled(18),
                        ),
                        prefixIconConstraints: BoxConstraints(
                          minWidth: scaled(34),
                          minHeight: scaled(36),
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ),
                SizedBox(width: scaled(8)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionChips() {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    const suggestions = [
      'أنشطة مفيدة للأطفال في المنزل',
      'كيفية التعامل مع نوبات الغضب؟',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      padding: EdgeInsets.symmetric(horizontal: scaled(8)),
      physics: const BouncingScrollPhysics(),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          for (var index = 0; index < suggestions.length; index++) ...[
            _buildSuggestionChip(suggestions[index]),
            if (index != suggestions.length - 1) SizedBox(width: scaled(8)),
          ],
        ],
      ),
    );
  }

  Widget _buildSuggestionChip(String label) {
    final scale = _screenScale(context);
    double scaled(double value) => value * scale;

    return InkWell(
      borderRadius: BorderRadius.circular(scaled(16)),
      onTap: () {
        _messageController.text = label;
        _messageController.selection = TextSelection.collapsed(
          offset: _messageController.text.length,
        );
      },
      child: Container(
        height: scaled(29),
        padding: EdgeInsets.symmetric(horizontal: scaled(12)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(scaled(16)),
          border: Border.all(color: const Color(0xFFDADDF5)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          textDirection: TextDirection.rtl,
          style: GoogleFonts.cairo(
            color: const Color(0xFF6D69A9),
            fontSize: scaled(10),
            fontWeight: FontWeight.w600,
            height: 1,
          ),
        ),
      ),
    );
  }
}

// CustomPainter للخط المنقط
class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.scale,
    required this.onTap,
  });

  final IconData icon;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    double scaled(double value) => value * scale;

    return Material(
      color: const Color(0xFFF1F2FD),
      borderRadius: BorderRadius.circular(scaled(9)),
      child: InkWell(
        borderRadius: BorderRadius.circular(scaled(9)),
        onTap: onTap,
        child: SizedBox(
          width: scaled(47),
          height: scaled(47),
          child: Icon(
            icon,
            color: const Color(0xFF8E87CC),
            size: scaled(29),
          ),
        ),
      ),
    );
  }
}

class DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const dashWidth = 5;
    const dashSpace = 5;
    double startY = 0;

    while (startY < size.height) {
      canvas.drawLine(
        Offset(0, startY),
        Offset(0, startY + dashWidth),
        paint,
      );
      startY += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
