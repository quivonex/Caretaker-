import 'package:flutter/material.dart';

import '../../models/documents/document_model.dart';
import '../../widgets/tables/resource_page.dart';
import '../shared/document_resources.dart';

class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      ResourcePage<DocumentModel>(config: documentConfig(context));
}
