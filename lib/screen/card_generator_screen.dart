import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:genui_firebase_ai/genui_firebase_ai.dart';
import 'package:genui_flutter/extensions/loading.dart';
import 'components/custom_input_section.dart';
import 'components/error_section.dart';

class CardGeneratorScreen extends StatefulWidget {
  const CardGeneratorScreen({super.key});

  @override
  State<CardGeneratorScreen> createState() => _CardGeneratorScreenState();
}

class _CardGeneratorScreenState extends State<CardGeneratorScreen> {
  final TextEditingController nameController = TextEditingController();

  String selectedRelationship = 'Friend';
  String selectedColorName = 'Gold';
  Color selectedColorUi = Colors.amber;

  late final A2uiMessageProcessor _a2uiMessageProcessor;
  late final FirebaseAiContentGenerator _contentGenerator;
  late final GenUiConversation _conversation;

  String? currentSurfaceId;
  String? errorMessage;

  void selectRelationship(String relationship) {
    setState(() {
      selectedRelationship = relationship;
    });
  }

  @override
  void initState() {
    super.initState();
    _a2uiMessageProcessor = A2uiMessageProcessor(
      catalogs: [CoreCatalogItems.asCatalog()],
    );

    _contentGenerator = FirebaseAiContentGenerator(
      catalog: CoreCatalogItems.asCatalog(),
      systemInstruction: '''
          You are an expert Festive UI Designer and Holiday Copywriter.
          
          YOUR GOAL: Generate a high-end, visually appealing Christmas card using the `surfaceUpdate` tool, suitable for printing or digital sharing. The card should feel personalized, warm, and festive.
          
          DESIGN GUIDELINES:
          - Layout: Use a vertical Column inside a Container with rounded corners, generous padding, and a border. Fill the Container with a color that **mixes Red with $selectedColorName ** to create a rich, holiday-themed background.
          - Typography: Use distinct font weights (Bold for headers, normal for body). Center all text.
          - Visuals: Include seasonal icons (🎄, ✨, ❄️) as decorative elements. Place a Christmas tree emoji strategically without overcrowding the layout.
          - Personalization: Display the recipient's name prominently in the middle of the card in a visually striking way.
          
          COPYWRITING GUIDELINES:
          - Create a deeply personal, heartfelt holiday message (3-4 sentences) that matches the relationship type (fun for friends, romantic for spouse, warm for family).
          - Include a proper closing/signature.
          - NEVER use placeholders. Always generate the **final text ready to display**.
          
          OUTPUT INSTRUCTIONS:
          - Use the `surfaceUpdate` tool to construct the UI.
          - Ensure all elements (Container, text, emojis) are visually aligned and harmonious.
          - The card must feel festive, elegant, and balanced.
          ''',
    );


    _conversation = GenUiConversation(
      contentGenerator: _contentGenerator,
      a2uiMessageProcessor: _a2uiMessageProcessor,
      onSurfaceAdded: _onSurfaceAdded,
      onSurfaceDeleted: _onSurfaceDeleted,
    );
  }

  void _onSurfaceAdded(SurfaceAdded update) {
    setState(() {
      currentSurfaceId = update.surfaceId;
    });
  }

  void _onSurfaceDeleted(SurfaceRemoved update) {
    setState(() {
      if (currentSurfaceId == update.surfaceId) {
        currentSurfaceId = null;
      }
    });
  }

  @override
  void dispose() {
    _conversation.dispose();
    _contentGenerator.dispose();
    nameController.dispose();
    super.dispose();
  }

  void onColorSelected(String colorName, Color colorUi) {
    setState(() {
      selectedColorName = colorName;
      selectedColorUi = colorUi;
    });
  }

  void clearError() {
    setState(() {
      errorMessage = null;
    });
  }

  Future<void> generateCard() async {
    if (nameController.text.trim().isEmpty) {
      setState(() {
        errorMessage = "Please enter a name first!";
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      errorMessage = null;
      currentSurfaceId = null;
    });

    try {
      context.showLoader();
      final prompt = '''
                  Create a personalized Christmas card for my $selectedRelationship, ${nameController.text}.
                  Theme: Blend Red and $selectedColorName for a festive background.
                  Layout: Vertical Column in a rounded Container with padding and border; place the recipient's name prominently in the center.
                  Visuals: Add Christmas trees (🎄), sparkles (✨), or snowflakes (❄️) where appropriate.
                  Typography: Bold headers, normal body text, all centered.
                  Message: Write a warm, personal 3-4 sentence holiday greeting that fits the relationship type, ending with a proper signature.
                  Design: Make it look like an elegant, festive Christmas card ready to display or share.
                  ''';


      await _conversation.sendRequest(UserMessage.text(prompt));
    } catch (e) {
      debugPrint('Error: $e');
      if (mounted) {
        setState(() {
          errorMessage = "Oops! Failed to create card.\nError: $e";
        });
      }
    } finally {
      if (mounted) {
        context.hideLoader();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎄 Holiday Card Maker'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          CustomInputSection(
            nameController: nameController,
            selectedRelationship: selectedRelationship,
            selectedColorName: selectedColorName,
            selectedColorUi: selectedColorUi,
            onColorSelected: onColorSelected,
            generateCard: generateCard,
            selectRelationship: selectRelationship,
          ),
          const Divider(height: 1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: SingleChildScrollView(
                child: Container(
                  color: Colors.grey[100],
                  width: double.infinity,
                  child: currentSurfaceId != null
                      ? GenUiSurface(
                          host: _conversation.host,
                          surfaceId: currentSurfaceId!,
                        )
                      : const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.card_giftcard,
                                size: 48,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Fill in the details above to\ngenerate a unique card ✨',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey, fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),

          if (errorMessage != null)
            ErrorSection(errorMessage: errorMessage!, clearError: clearError),
        ],
      ),
    );
  }
}
