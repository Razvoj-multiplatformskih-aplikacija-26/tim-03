import 'package:use_cases/use_cases.dart';

const serverUnreachableMessage = 'Nema veze sa serverom.';
const sessionExpiredMessage = 'Prijava je istekla. Prijavite se ponovo.';
const accountDeletedMessage = 'Vaš korisnički nalog je obrisan.';

String failureMessage(Object? cause) => switch (cause) {
  RepositoryException(failure: RepositoryFailure.unreachable) => serverUnreachableMessage,
  RepositoryException(failure: RepositoryFailure.serverError) => 'Greška na serveru.',
  RepositoryException(failure: RepositoryFailure.refused) => 'Server nije prihvatio zahtev.',
  RepositoryException(failure: RepositoryFailure.sessionExpired) => sessionExpiredMessage,
  RepositoryException(failure: RepositoryFailure.accountDeleted) => accountDeletedMessage,
  _ => 'Podaci trenutno nisu dostupni.',
};
