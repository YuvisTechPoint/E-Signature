import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/scanned_document.dart';

class DocumentProvider with ChangeNotifier {
  List<ScannedDocument> _documents = [];
  List<String> _currentScanImages = [];

  List<ScannedDocument> get documents => _documents;
  List<String> get currentScanImages => _currentScanImages;

  DocumentProvider() {
    loadDocuments();
  }

  void addImageToCurrentScan(String imagePath) {
    _currentScanImages.add(imagePath);
    notifyListeners();
  }

  void removeImageFromCurrentScan(int index) {
    _currentScanImages.removeAt(index);
    notifyListeners();
  }

  void clearCurrentScan() {
    _currentScanImages.clear();
    notifyListeners();
  }

  Future<void> saveDocument(String name, {String? pdfPath}) async {
    final doc = ScannedDocument(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      imagePaths: List.from(_currentScanImages),
      pdfPath: pdfPath,
      createdAt: DateTime.now(),
      modifiedAt: DateTime.now(),
    );

    _documents.add(doc);
    await _saveToStorage();
    clearCurrentScan();
    notifyListeners();
  }

  Future<void> deleteDocument(String id) async {
    _documents.removeWhere((doc) => doc.id == id);
    await _saveToStorage();
    notifyListeners();
  }

  Future<void> renameDocument(String id, String newName) async {
    final index = _documents.indexWhere((doc) => doc.id == id);
    if (index != -1) {
      _documents[index].name = newName;
      _documents[index].modifiedAt = DateTime.now();
      await _saveToStorage();
      notifyListeners();
    }
  }

  Future<void> loadDocuments() async {
    try {
      // For web, use localStorage
      final jsonString = _getFromLocalStorage('documents');
      if (jsonString != null) {
        final List<dynamic> jsonList = json.decode(jsonString);
        _documents = jsonList.map((json) => ScannedDocument.fromJson(json)).toList();
        notifyListeners();
      }
    } catch (e) {
      print('Error loading documents: $e');
    }
  }

  Future<void> _saveToStorage() async {
    try {
      // For web, use localStorage
      final jsonString = json.encode(_documents.map((doc) => doc.toJson()).toList());
      _saveToLocalStorage('documents', jsonString);
    } catch (e) {
      print('Error saving documents: $e');
    }
  }

  String? _getFromLocalStorage(String key) {
    // This is a placeholder - in a real web app, you'd use dart:html or shared_preferences
    return null;
  }

  void _saveToLocalStorage(String key, String value) {
    // This is a placeholder - in a real web app, you'd use dart:html or shared_preferences
  }

  void updateCurrentScanImages(List<String> images) {
    _currentScanImages = images;
    notifyListeners();
  }

  Future<void> updateDocument(ScannedDocument updatedDocument) async {
    final index = _documents.indexWhere((doc) => doc.id == updatedDocument.id);
    if (index != -1) {
      _documents[index] = updatedDocument;
      _documents[index].modifiedAt = DateTime.now();
      await _saveToStorage();
      notifyListeners();
    }
  }
}
