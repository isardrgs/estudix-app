# Estudix (Flutter App)

Aplicativo móvel do **Estudix** feito em Flutter.

## Como rodar

1. Instale as dependências:
   ```bash
   flutter pub get
   ```
2. Copie `.env.example` para `.env` e preencha `SUPABASE_URL`, `SUPABASE_ANON_KEY` e `API_BASE_URL`.
3. Execute o app:
   ```bash
   flutter run --dart-define-from-file=.env
   ```

## Testes

```bash
flutter test
```
