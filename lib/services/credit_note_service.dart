import '../models/credit_note.dart';
import 'http_service.dart';

class CreditNoteException implements Exception {
  final String message;
  final int? statusCode;

  CreditNoteException(this.message, {this.statusCode});

  @override
  String toString() => 'CreditNoteException: $message';
}

/// Génère un avoir depuis une vente
Future<CreditNote> createCreditNoteFromSale(
  String saleId,
  CreateCreditNoteRequest request,
) async {
  try {
    final response = await HttpService().post(
      '/sales/$saleId/credit-note',
      data: request.toJson(),
    );

    switch (response.statusCode) {
      case 201:
        return CreditNote.fromJson(response.data as Map<String, dynamic>);
      case 404:
        throw CreditNoteException('Vente non trouvée', statusCode: 404);
      case 409:
        throw CreditNoteException(
          'Un avoir existe déjà pour cette vente',
          statusCode: 409,
        );
      case 400:
        final message = HttpService.extractErrorMessage(
          response.data,
          fallback: 'Erreur de validation',
        );
        throw CreditNoteException(message, statusCode: 400);
      case 403:
        throw CreditNoteException(
          'Accès refusé. Vous n\'avez pas les droits pour générer un avoir.',
          statusCode: 403,
        );
      case 401:
        throw CreditNoteException(
          'Session expirée. Veuillez vous reconnecter.',
          statusCode: 401,
        );
      default:
        throw CreditNoteException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
          statusCode: response.statusCode,
        );
    }
  } on HttpServiceException catch (error) {
    throw CreditNoteException(error.message);
  }
}

/// Liste les avoirs avec filtres optionnels
Future<CreditNotesResponse> fetchCreditNotes({
  String? status,
  String? branchId,
  int page = 1,
  int limit = 20,
}) async {
  try {
    final queryParams = <String, dynamic>{'page': page, 'limit': limit};

    if (status != null) {
      queryParams['status'] = status;
    }

    if (branchId != null) {
      queryParams['branchId'] = branchId;
    }

    final response = await HttpService().get(
      '/credit-notes',
      queryParameters: queryParams,
    );

    switch (response.statusCode) {
      case 200:
        return CreditNotesResponse.fromJson(
          response.data as Map<String, dynamic>,
        );
      case 401:
        throw CreditNoteException(
          'Session expirée. Veuillez vous reconnecter.',
          statusCode: 401,
        );
      default:
        throw CreditNoteException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
          statusCode: response.statusCode,
        );
    }
  } on HttpServiceException catch (error) {
    throw CreditNoteException(error.message);
  }
}

/// Récupère le détail d'un avoir
Future<CreditNote> fetchCreditNoteDetail(String creditNoteId) async {
  try {
    final response = await HttpService().get('/credit-notes/$creditNoteId');

    switch (response.statusCode) {
      case 200:
        return CreditNote.fromJson(response.data as Map<String, dynamic>);
      case 404:
        throw CreditNoteException('Avoir non trouvé', statusCode: 404);
      case 401:
        throw CreditNoteException(
          'Session expirée. Veuillez vous reconnecter.',
          statusCode: 401,
        );
      default:
        throw CreditNoteException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
          statusCode: response.statusCode,
        );
    }
  } on HttpServiceException catch (error) {
    throw CreditNoteException(error.message);
  }
}

/// Annule un avoir (admin uniquement)
Future<CreditNote> cancelCreditNote(String creditNoteId) async {
  try {
    final response = await HttpService().patch(
      '/credit-notes/$creditNoteId/cancel',
    );

    switch (response.statusCode) {
      case 200:
        return CreditNote.fromJson(response.data as Map<String, dynamic>);
      case 404:
        throw CreditNoteException('Avoir non trouvé', statusCode: 404);
      case 403:
        throw CreditNoteException(
          'Accès refusé. Seul un admin peut annuler un avoir.',
          statusCode: 403,
        );
      case 400:
        throw CreditNoteException(
          'Cet avoir ne peut pas être annulé (déjà utilisé ou déjà annulé)',
          statusCode: 400,
        );
      case 401:
        throw CreditNoteException(
          'Session expirée. Veuillez vous reconnecter.',
          statusCode: 401,
        );
      default:
        throw CreditNoteException(
          HttpService.extractErrorMessage(
            response.data,
            fallback: 'Erreur ${response.statusCode}',
          ),
          statusCode: response.statusCode,
        );
    }
  } on HttpServiceException catch (error) {
    throw CreditNoteException(error.message);
  }
}
