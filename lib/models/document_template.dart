import 'signature.dart';
import 'package:flutter/material.dart';

enum TemplateCategory {
  legal,
  business,
  personal,
  realEstate,
  employment,
  medical,
  financial,
}

extension TemplateCategoryExtension on TemplateCategory {
  String get name {
    switch (this) {
      case TemplateCategory.legal:
        return 'Legal';
      case TemplateCategory.business:
        return 'Business';
      case TemplateCategory.personal:
        return 'Personal';
      case TemplateCategory.realEstate:
        return 'Real Estate';
      case TemplateCategory.employment:
        return 'Employment';
      case TemplateCategory.medical:
        return 'Medical';
      case TemplateCategory.financial:
        return 'Financial';
    }
  }

  String toLowerCase() => name.toLowerCase();
  String toUpperCase() => name.toUpperCase();
}

class DocumentTemplate {
  final String id;
  final String name;
  final String description;
  final TemplateCategory category;
  final String content; // HTML or PDF content
  final List<TemplateField> fields;
  final List<SignaturePlaceholder> signaturePlaceholders;
  final String thumbnailUrl;
  final bool isPremium;
  final int usageCount;
  final DateTime createdAt;
  final DateTime lastModified;
  final bool isCustom;
  final double rating;
  final int downloadCount;
  final String previewImage;
  final DateTime updatedAt;

  DocumentTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.content,
    required this.fields,
    required this.signaturePlaceholders,
    required this.thumbnailUrl,
    this.isPremium = false,
    this.usageCount = 0,
    required this.createdAt,
    required this.lastModified,
    this.isCustom = false,
    this.rating = 0.0,
    this.downloadCount = 0,
    this.previewImage = '',
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? lastModified;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category.toString(),
      'content': content,
      'fields': fields.map((f) => f.toJson()).toList(),
      'signaturePlaceholders': signaturePlaceholders.map((s) => s.toJson()).toList(),
      'thumbnailUrl': thumbnailUrl,
      'isPremium': isPremium,
      'usageCount': usageCount,
      'createdAt': createdAt.toIso8601String(),
      'lastModified': lastModified.toIso8601String(),
      'isCustom': isCustom,
      'rating': rating,
      'downloadCount': downloadCount,
      'previewImage': previewImage,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory DocumentTemplate.fromJson(Map<String, dynamic> json) {
    return DocumentTemplate(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      category: TemplateCategory.values.firstWhere(
        (e) => e.toString() == json['category'],
        orElse: () => TemplateCategory.personal,
      ),
      content: json['content'],
      fields: (json['fields'] as List)
          .map((f) => TemplateField.fromJson(f))
          .toList(),
      signaturePlaceholders: (json['signaturePlaceholders'] as List)
          .map((s) => SignaturePlaceholder.fromJson(s))
          .toList(),
      thumbnailUrl: json['thumbnailUrl'],
      isPremium: json['isPremium'] ?? false,
      usageCount: json['usageCount'] ?? 0,
      createdAt: DateTime.parse(json['createdAt']),
      lastModified: DateTime.parse(json['lastModified']),
      isCustom: json['isCustom'] ?? false,
      rating: (json['rating'] ?? 0.0).toDouble(),
      downloadCount: json['downloadCount'] ?? 0,
      previewImage: json['previewImage'] ?? '',
      updatedAt: json['updatedAt'] != null ? DateTime.parse(json['updatedAt']) : DateTime.parse(json['lastModified']),
    );
  }

  DocumentTemplate copyWith({
    String? id,
    String? name,
    String? description,
    TemplateCategory? category,
    String? content,
    List<TemplateField>? fields,
    List<SignaturePlaceholder>? signaturePlaceholders,
    String? thumbnailUrl,
    bool? isPremium,
    int? usageCount,
    DateTime? createdAt,
    DateTime? lastModified,
  }) {
    return DocumentTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      content: content ?? this.content,
      fields: fields ?? this.fields,
      signaturePlaceholders: signaturePlaceholders ?? this.signaturePlaceholders,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isPremium: isPremium ?? this.isPremium,
      usageCount: usageCount ?? this.usageCount,
      createdAt: createdAt ?? this.createdAt,
      lastModified: lastModified ?? this.lastModified,
    );
  }
}

class TemplateField {
  final String id;
  final String name;
  final FieldType type;
  final String placeholder;
  final bool isRequired;
  final String? defaultValue;
  final Rect position;
  final Map<String, dynamic> properties;

  TemplateField({
    required this.id,
    required this.name,
    required this.type,
    required this.placeholder,
    this.isRequired = false,
    this.defaultValue,
    required this.position,
    this.properties = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.toString(),
      'placeholder': placeholder,
      'isRequired': isRequired,
      'defaultValue': defaultValue,
      'position': {
        'left': position.left,
        'top': position.top,
        'right': position.right,
        'bottom': position.bottom,
      },
      'properties': properties,
    };
  }

  factory TemplateField.fromJson(Map<String, dynamic> json) {
    final pos = json['position'];
    return TemplateField(
      id: json['id'],
      name: json['name'],
      type: FieldType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => FieldType.text,
      ),
      placeholder: json['placeholder'],
      isRequired: json['isRequired'] ?? false,
      defaultValue: json['defaultValue'],
      position: Rect.fromLTRB(
        pos['left'].toDouble(),
        pos['top'].toDouble(),
        pos['right'].toDouble(),
        pos['bottom'].toDouble(),
      ),
      properties: Map<String, dynamic>.from(json['properties'] ?? {}),
    );
  }
}

class SignaturePlaceholder {
  final String id;
  final String label;
  final SignatureType type;
  final Rect position;
  final bool isRequired;
  final String? signerName;
  final String? signerEmail;

  SignaturePlaceholder({
    required this.id,
    required this.label,
    required this.type,
    required this.position,
    this.isRequired = true,
    this.signerName,
    this.signerEmail,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'type': type.toString(),
      'position': {
        'left': position.left,
        'top': position.top,
        'right': position.right,
        'bottom': position.bottom,
      },
      'isRequired': isRequired,
      'signerName': signerName,
      'signerEmail': signerEmail,
    };
  }

  factory SignaturePlaceholder.fromJson(Map<String, dynamic> json) {
    final pos = json['position'];
    return SignaturePlaceholder(
      id: json['id'],
      label: json['label'],
      type: SignatureType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => SignatureType.personal,
      ),
      position: Rect.fromLTRB(
        pos['left'].toDouble(),
        pos['top'].toDouble(),
        pos['right'].toDouble(),
        pos['bottom'].toDouble(),
      ),
      isRequired: json['isRequired'] ?? true,
      signerName: json['signerName'],
      signerEmail: json['signerEmail'],
    );
  }
}

enum FieldType {
  text,
  email,
  phone,
  date,
  number,
  checkbox,
  radio,
  select,
  textarea,
  signature,
  initial,
}

// Predefined templates
class TemplateLibrary {
  static List<DocumentTemplate> getPredefinedTemplates() {
    return [
      _createRentAgreementTemplate(),
      _createOfferLetterTemplate(),
      _createNDATemplate(),
      _createConsentFormTemplate(),
      _createEmploymentContractTemplate(),
      _createInvoiceTemplate(),
      _createPurchaseAgreementTemplate(),
      _createLeaseAgreementTemplate(),
    ];
  }

  static DocumentTemplate _createRentAgreementTemplate() {
    return DocumentTemplate(
      id: 'rent_agreement_001',
      name: 'Rent Agreement',
      description: 'Standard residential lease agreement template',
      category: TemplateCategory.realEstate,
      content: _getRentAgreementContent(),
      fields: [
        TemplateField(
          id: 'tenant_name',
          name: 'Tenant Name',
          type: FieldType.text,
          placeholder: 'Enter tenant full name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 200, 400, 230),
        ),
        TemplateField(
          id: 'landlord_name',
          name: 'Landlord Name',
          type: FieldType.text,
          placeholder: 'Enter landlord full name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 250, 400, 280),
        ),
        TemplateField(
          id: 'property_address',
          name: 'Property Address',
          type: FieldType.textarea,
          placeholder: 'Enter complete property address',
          isRequired: true,
          position: const Rect.fromLTRB(100, 300, 500, 350),
        ),
        TemplateField(
          id: 'rent_amount',
          name: 'Monthly Rent',
          type: FieldType.number,
          placeholder: 'Enter monthly rent amount',
          isRequired: true,
          position: const Rect.fromLTRB(100, 370, 300, 400),
        ),
        TemplateField(
          id: 'lease_start_date',
          name: 'Lease Start Date',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(100, 420, 300, 450),
        ),
        TemplateField(
          id: 'lease_end_date',
          name: 'Lease End Date',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(350, 420, 550, 450),
        ),
      ],
      signaturePlaceholders: [
        SignaturePlaceholder(
          id: 'tenant_signature',
          label: 'Tenant Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 500, 400, 600),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'landlord_signature',
          label: 'Landlord Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 650, 400, 750),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'witness_signature',
          label: 'Witness Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 800, 400, 900),
          isRequired: false,
        ),
      ],
      thumbnailUrl: 'assets/templates/rent_agreement_thumb.png',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      lastModified: DateTime.now().subtract(const Duration(days: 5)),
    );
  }

  static DocumentTemplate _createOfferLetterTemplate() {
    return DocumentTemplate(
      id: 'offer_letter_001',
      name: 'Job Offer Letter',
      description: 'Professional job offer letter template',
      category: TemplateCategory.employment,
      content: _getOfferLetterContent(),
      fields: [
        TemplateField(
          id: 'candidate_name',
          name: 'Candidate Name',
          type: FieldType.text,
          placeholder: 'Enter candidate full name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 200, 400, 230),
        ),
        TemplateField(
          id: 'position_title',
          name: 'Position Title',
          type: FieldType.text,
          placeholder: 'Enter job title',
          isRequired: true,
          position: const Rect.fromLTRB(100, 250, 400, 280),
        ),
        TemplateField(
          id: 'start_date',
          name: 'Start Date',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(100, 300, 300, 330),
        ),
        TemplateField(
          id: 'salary',
          name: 'Annual Salary',
          type: FieldType.number,
          placeholder: 'Enter salary amount',
          isRequired: true,
          position: const Rect.fromLTRB(100, 350, 300, 380),
        ),
        TemplateField(
          id: 'hr_manager',
          name: 'HR Manager',
          type: FieldType.text,
          placeholder: 'Enter HR manager name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 400, 400, 430),
        ),
      ],
      signaturePlaceholders: [
        SignaturePlaceholder(
          id: 'hr_signature',
          label: 'HR Manager Signature',
          type: SignatureType.business,
          position: const Rect.fromLTRB(100, 500, 400, 600),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'candidate_signature',
          label: 'Candidate Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 650, 400, 750),
          isRequired: true,
        ),
      ],
      thumbnailUrl: 'assets/templates/offer_letter_thumb.png',
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
      lastModified: DateTime.now().subtract(const Duration(days: 3)),
    );
  }

  static DocumentTemplate _createNDATemplate() {
    return DocumentTemplate(
      id: 'nda_001',
      name: 'Non-Disclosure Agreement',
      description: 'Confidentiality agreement template',
      category: TemplateCategory.legal,
      content: _getNDAContent(),
      fields: [
        TemplateField(
          id: 'disclosing_party',
          name: 'Disclosing Party',
          type: FieldType.text,
          placeholder: 'Enter disclosing party name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 200, 400, 230),
        ),
        TemplateField(
          id: 'receiving_party',
          name: 'Receiving Party',
          type: FieldType.text,
          placeholder: 'Enter receiving party name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 250, 400, 280),
        ),
        TemplateField(
          id: 'effective_date',
          name: 'Effective Date',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(100, 300, 300, 330),
        ),
        TemplateField(
          id: 'expiry_date',
          name: 'Expiry Date',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(350, 300, 550, 330),
        ),
      ],
      signaturePlaceholders: [
        SignaturePlaceholder(
          id: 'disclosing_party_signature',
          label: 'Disclosing Party Signature',
          type: SignatureType.business,
          position: const Rect.fromLTRB(100, 500, 400, 600),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'receiving_party_signature',
          label: 'Receiving Party Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 650, 400, 750),
          isRequired: true,
        ),
      ],
      thumbnailUrl: 'assets/templates/nda_thumb.png',
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
      lastModified: DateTime.now().subtract(const Duration(days: 2)),
    );
  }

  static DocumentTemplate _createConsentFormTemplate() {
    return DocumentTemplate(
      id: 'consent_form_001',
      name: 'Medical Consent Form',
      description: 'Patient consent form template',
      category: TemplateCategory.medical,
      content: _getConsentFormContent(),
      fields: [
        TemplateField(
          id: 'patient_name',
          name: 'Patient Name',
          type: FieldType.text,
          placeholder: 'Enter patient full name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 200, 400, 230),
        ),
        TemplateField(
          id: 'patient_dob',
          name: 'Date of Birth',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(100, 250, 300, 280),
        ),
        TemplateField(
          id: 'procedure_name',
          name: 'Procedure Name',
          type: FieldType.text,
          placeholder: 'Enter procedure name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 300, 500, 330),
        ),
        TemplateField(
          id: 'physician_name',
          name: 'Physician Name',
          type: FieldType.text,
          placeholder: 'Enter physician name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 350, 400, 380),
        ),
      ],
      signaturePlaceholders: [
        SignaturePlaceholder(
          id: 'patient_signature',
          label: 'Patient Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 500, 400, 600),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'physician_signature',
          label: 'Physician Signature',
          type: SignatureType.business,
          position: const Rect.fromLTRB(100, 650, 400, 750),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'witness_signature',
          label: 'Witness Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 800, 400, 900),
          isRequired: false,
        ),
      ],
      thumbnailUrl: 'assets/templates/consent_form_thumb.png',
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
      lastModified: DateTime.now().subtract(const Duration(days: 1)),
    );
  }

  static DocumentTemplate _createEmploymentContractTemplate() {
    return DocumentTemplate(
      id: 'employment_contract_001',
      name: 'Employment Contract',
      description: 'Standard employment contract template',
      category: TemplateCategory.employment,
      content: _getEmploymentContractContent(),
      fields: [
        TemplateField(
          id: 'employee_name',
          name: 'Employee Name',
          type: FieldType.text,
          placeholder: 'Enter employee full name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 200, 400, 230),
        ),
        TemplateField(
          id: 'job_title',
          name: 'Job Title',
          type: FieldType.text,
          placeholder: 'Enter job title',
          isRequired: true,
          position: const Rect.fromLTRB(100, 250, 400, 280),
        ),
        TemplateField(
          id: 'start_date',
          name: 'Start Date',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(100, 300, 300, 330),
        ),
        TemplateField(
          id: 'salary',
          name: 'Annual Salary',
          type: FieldType.number,
          placeholder: 'Enter salary amount',
          isRequired: true,
          position: const Rect.fromLTRB(100, 350, 300, 380),
        ),
        TemplateField(
          id: 'company_name',
          name: 'Company Name',
          type: FieldType.text,
          placeholder: 'Enter company name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 400, 400, 430),
        ),
      ],
      signaturePlaceholders: [
        SignaturePlaceholder(
          id: 'employee_signature',
          label: 'Employee Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 500, 400, 600),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'employer_signature',
          label: 'Employer Signature',
          type: SignatureType.business,
          position: const Rect.fromLTRB(100, 650, 400, 750),
          isRequired: true,
        ),
      ],
      thumbnailUrl: 'assets/templates/employment_contract_thumb.png',
      createdAt: DateTime.now().subtract(const Duration(days: 25)),
      lastModified: DateTime.now().subtract(const Duration(days: 4)),
    );
  }

  static DocumentTemplate _createInvoiceTemplate() {
    return DocumentTemplate(
      id: 'invoice_001',
      name: 'Invoice Template',
      description: 'Professional invoice template',
      category: TemplateCategory.business,
      content: _getInvoiceContent(),
      fields: [
        TemplateField(
          id: 'invoice_number',
          name: 'Invoice Number',
          type: FieldType.text,
          placeholder: 'Enter invoice number',
          isRequired: true,
          position: const Rect.fromLTRB(100, 200, 300, 230),
        ),
        TemplateField(
          id: 'client_name',
          name: 'Client Name',
          type: FieldType.text,
          placeholder: 'Enter client name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 250, 400, 280),
        ),
        TemplateField(
          id: 'invoice_date',
          name: 'Invoice Date',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(100, 300, 300, 330),
        ),
        TemplateField(
          id: 'due_date',
          name: 'Due Date',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(350, 300, 550, 330),
        ),
        TemplateField(
          id: 'amount',
          name: 'Amount',
          type: FieldType.number,
          placeholder: 'Enter amount',
          isRequired: true,
          position: const Rect.fromLTRB(100, 350, 300, 380),
        ),
      ],
      signaturePlaceholders: [
        SignaturePlaceholder(
          id: 'vendor_signature',
          label: 'Vendor Signature',
          type: SignatureType.business,
          position: const Rect.fromLTRB(100, 500, 400, 600),
          isRequired: true,
        ),
      ],
      thumbnailUrl: 'assets/templates/invoice_thumb.png',
      createdAt: DateTime.now().subtract(const Duration(days: 12)),
      lastModified: DateTime.now().subtract(const Duration(days: 2)),
    );
  }

  static DocumentTemplate _createPurchaseAgreementTemplate() {
    return DocumentTemplate(
      id: 'purchase_agreement_001',
      name: 'Purchase Agreement',
      description: 'Property purchase agreement template',
      category: TemplateCategory.realEstate,
      content: _getPurchaseAgreementContent(),
      fields: [
        TemplateField(
          id: 'buyer_name',
          name: 'Buyer Name',
          type: FieldType.text,
          placeholder: 'Enter buyer name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 200, 400, 230),
        ),
        TemplateField(
          id: 'seller_name',
          name: 'Seller Name',
          type: FieldType.text,
          placeholder: 'Enter seller name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 250, 400, 280),
        ),
        TemplateField(
          id: 'property_address',
          name: 'Property Address',
          type: FieldType.textarea,
          placeholder: 'Enter property address',
          isRequired: true,
          position: const Rect.fromLTRB(100, 300, 500, 350),
        ),
        TemplateField(
          id: 'purchase_price',
          name: 'Purchase Price',
          type: FieldType.number,
          placeholder: 'Enter purchase price',
          isRequired: true,
          position: const Rect.fromLTRB(100, 370, 300, 400),
        ),
        TemplateField(
          id: 'closing_date',
          name: 'Closing Date',
          type: FieldType.date,
          placeholder: 'MM/DD/YYYY',
          isRequired: true,
          position: const Rect.fromLTRB(100, 420, 300, 450),
        ),
      ],
      signaturePlaceholders: [
        SignaturePlaceholder(
          id: 'buyer_signature',
          label: 'Buyer Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 500, 400, 600),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'seller_signature',
          label: 'Seller Signature',
          type: SignatureType.personal,
          position: const Rect.fromLTRB(100, 650, 400, 750),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'agent_signature',
          label: 'Agent Signature',
          type: SignatureType.business,
          position: const Rect.fromLTRB(100, 800, 400, 900),
          isRequired: false,
        ),
      ],
      thumbnailUrl: 'assets/templates/purchase_agreement_thumb.png',
      createdAt: DateTime.now().subtract(const Duration(days: 18)),
      lastModified: DateTime.now().subtract(const Duration(days: 3)),
    );
  }

  static DocumentTemplate _createLeaseAgreementTemplate() {
    return DocumentTemplate(
      id: 'lease_agreement_001',
      name: 'Commercial Lease Agreement',
      description: 'Commercial property lease template',
      category: TemplateCategory.realEstate,
      content: _getLeaseAgreementContent(),
      fields: [
        TemplateField(
          id: 'tenant_name',
          name: 'Tenant Name',
          type: FieldType.text,
          placeholder: 'Enter tenant name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 200, 400, 230),
        ),
        TemplateField(
          id: 'landlord_name',
          name: 'Landlord Name',
          type: FieldType.text,
          placeholder: 'Enter landlord name',
          isRequired: true,
          position: const Rect.fromLTRB(100, 250, 400, 280),
        ),
        TemplateField(
          id: 'property_address',
          name: 'Property Address',
          type: FieldType.textarea,
          placeholder: 'Enter property address',
          isRequired: true,
          position: const Rect.fromLTRB(100, 300, 500, 350),
        ),
        TemplateField(
          id: 'lease_term',
          name: 'Lease Term (months)',
          type: FieldType.number,
          placeholder: 'Enter lease term',
          isRequired: true,
          position: const Rect.fromLTRB(100, 370, 300, 400),
        ),
        TemplateField(
          id: 'monthly_rent',
          name: 'Monthly Rent',
          type: FieldType.number,
          placeholder: 'Enter monthly rent',
          isRequired: true,
          position: const Rect.fromLTRB(100, 420, 300, 450),
        ),
      ],
      signaturePlaceholders: [
        SignaturePlaceholder(
          id: 'tenant_signature',
          label: 'Tenant Signature',
          type: SignatureType.business,
          position: const Rect.fromLTRB(100, 500, 400, 600),
          isRequired: true,
        ),
        SignaturePlaceholder(
          id: 'landlord_signature',
          label: 'Landlord Signature',
          type: SignatureType.business,
          position: const Rect.fromLTRB(100, 650, 400, 750),
          isRequired: true,
        ),
      ],
      thumbnailUrl: 'assets/templates/lease_agreement_thumb.png',
      createdAt: DateTime.now().subtract(const Duration(days: 8)),
      lastModified: DateTime.now().subtract(const Duration(days: 1)),
    );
  }

  // Template content placeholders (in real app, these would be full HTML/PDF content)
  static String _getRentAgreementContent() => 'Rent Agreement Template Content...';
  static String _getOfferLetterContent() => 'Job Offer Letter Template Content...';
  static String _getNDAContent() => 'NDA Template Content...';
  static String _getConsentFormContent() => 'Consent Form Template Content...';
  static String _getEmploymentContractContent() => 'Employment Contract Template Content...';
  static String _getInvoiceContent() => 'Invoice Template Content...';
  static String _getPurchaseAgreementContent() => 'Purchase Agreement Template Content...';
  static String _getLeaseAgreementContent() => 'Lease Agreement Template Content...';
}
