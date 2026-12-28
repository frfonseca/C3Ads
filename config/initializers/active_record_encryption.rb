# Token do YouTube nasce criptografado. Em produção as chaves vêm do ambiente;
# desenvolvimento e teste usam valores locais para a esteira subir sem cofre.
Rails.application.configure do
  if Rails.env.production?
    config.active_record.encryption.primary_key = ENV.fetch("ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY")
    config.active_record.encryption.deterministic_key = ENV.fetch("ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY")
    config.active_record.encryption.key_derivation_salt = ENV.fetch("ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT")
  else
    config.active_record.encryption.primary_key =
      ENV.fetch("ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY", "c3ads-dev-primary-key-32b!!")
    config.active_record.encryption.deterministic_key =
      ENV.fetch("ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY", "c3ads-dev-deterministic-key32")
    config.active_record.encryption.key_derivation_salt =
      ENV.fetch("ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT", "c3ads-dev-key-derivation-salt")
  end
end
