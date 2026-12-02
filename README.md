# Estudix

![Flutter](https://img.shields.io/badge/Flutter-3.50+-6040DE?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14+-3AE2F8?style=flat-square&logo=dart&logoColor=2E2E40)
![Platform](https://img.shields.io/badge/Android-APK-F68826?style=flat-square&logo=android&logoColor=white)

Aplicativo móvel de estudos gamificado com inteligência artificial. O Estudix transforma temas ou arquivos enviados pelo estudante (PDF, DOCX, TXT e imagens) em aulas estruturadas, quizzes variados, flashcards e acompanhamento com mentor virtual.

---

## Download para Android (APK)

Baixe a versão mais recente do aplicativo diretamente pelo link abaixo:

**[Baixar Estudix (APK - Android)](https://github.com/isardrgs/estudix-app/releases/latest/download/estudix.apk)**

Todas as versões publicadas também ficam disponíveis na página de [Releases](https://github.com/isardrgs/estudix-app/releases).

### Como instalar no celular
1. Baixe o arquivo `estudix.apk` no seu aparelho Android.
2. Abra o arquivo baixado no gerenciador de arquivos ou na barra de notificações.
3. Caso o Android solicite permissão, habilite **Instalar apps desconhecidos** para o navegador ou gerenciador de arquivos utilizado.
4. Conclua a instalação e abra o Estudix.

---

## Funcionalidades

- **Estudix Bot:** criação de matérias a partir de um assunto livre ou upload de materiais (PDF, DOCX, TXT, PNG e JPG), gerando automaticamente aulas em Markdown, quizzes e flashcards.
- **Prática e Exercícios:** questões de múltipla escolha, verdadeiro ou falso e discursivas com correção e feedback construtivo.
- **Flashcards:** revisão rápida por cartões com frente e verso.
- **Mentor IA:** chat contextualizado nos materiais da matéria para tirar dúvidas de forma didática.
- **Desempenho e Gamificação:** histórico de notas, gráfico de evolução, XP, medalhas e ranking.
- **Gerenciamento de Estudos:** busca, favoritos e exclusão de matérias.

---

## Stack

| Camada | Tecnologia |
| :--- | :--- |
| Mobile | Flutter (Dart 3.14+), Riverpod, GoRouter, Dio |
| UI e Gráficos | Material UI, Montserrat, `fl_chart`, `flutter_svg`, `font_awesome_flutter` |
| Autenticação | Supabase Auth |
| API / IA | FastAPI + Google Gemini + PostgreSQL (Supabase) |

---

## Como rodar em desenvolvimento

1. Instale as dependências:
   ```bash
   flutter pub get
   ```

2. Copie `.env.example` para `.env` e preencha as variáveis públicas:
   ```env
   SUPABASE_URL=https://seu-projeto.supabase.co
   SUPABASE_ANON_KEY=sua-chave-publica-anon
   API_BASE_URL=https://estudix-backend.onrender.com
   ```

3. Execute o aplicativo:
   ```bash
   flutter run --dart-define-from-file=.env
   ```

## Como gerar o APK de release

```bash
flutter build apk --release --dart-define-from-file=.env
```

O arquivo gerado ficará em `build/app/outputs/flutter-apk/app-release.apk`.

## Testes

```bash
flutter test
```
