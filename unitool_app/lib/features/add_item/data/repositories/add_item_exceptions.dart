class AddItemException implements Exception {
  const AddItemException(this.message);

  final String message;
}

class AddItemValidationException extends AddItemException {
  const AddItemValidationException(super.message);
}

class AddItemStorageException extends AddItemException {
  const AddItemStorageException() : super('Failed to upload images.');
}

class AddItemStoragePermissionException extends AddItemException {
  const AddItemStoragePermissionException()
    : super('Image upload is not allowed yet. Please check storage policies.');
}

class AddItemDatabaseException extends AddItemException {
  const AddItemDatabaseException() : super('Failed to create item.');
}

class AddItemNetworkException extends AddItemException {
  const AddItemNetworkException()
    : super('Please check your internet connection.');
}

class AddItemAuthenticationException extends AddItemException {
  const AddItemAuthenticationException()
    : super('Please sign in before listing an item.');
}
