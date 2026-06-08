# Araras Brecho

Aplicacao Flutter Web para gestao simples de um brecho, com autenticacao via Firebase, busca de roupas no Firestore, favoritos, carrinho, pedidos e consulta de CEP com ViaCEP.

## Tecnologias

- Flutter
- Firebase Authentication
- Cloud Firestore
- Firebase Hosting
- ViaCEP

## Funcionalidades atuais

- Login, cadastro e redefinicao de senha
- Catalogo de roupas salvo no Firestore
- Pesquisa e ordenacao de roupas
- Favoritos por usuario
- Carrinho por usuario
- Criacao de pedidos com endereco de entrega
- Consulta de CEP via API publica ViaCEP
- Controle de estoque com campo `quantidade`

## Requisitos para rodar

Antes de executar o projeto, tenha instalado:

- Flutter SDK
- Google Chrome
- Firebase CLI
- Git

Comandos uteis para conferir:

```powershell
flutter --version
firebase --version
git --version
```

## Como clonar e rodar

1. Clonar o repositorio:

```powershell
git clone <URL_DO_REPOSITORIO>
cd projeto_mobile
```

2. Baixar as dependencias:

```powershell
flutter pub get
```

3. Rodar o projeto na web:

```powershell
flutter run -d chrome
```

## Observacoes sobre Firebase

Este projeto ja esta configurado para usar Firebase atraves do arquivo `lib/firebase_options.dart`.

Para funcionar corretamente, o projeto Firebase precisa ter:

- Authentication com provedor `Email/Password` ativado
- Firestore Database criado no banco `default`

Colecoes usadas atualmente:

- `users`
- `roupas`
- `favorites`
- `cart_items`
- `pedidos`

## Dados mock

Para testar melhor a interface, a colecao `roupas` deve possuir documentos com estes campos:

- `nome`
- `tipo`
- `tamanho`
- `estado`
- `preco`
- `quantidade`

## Como gerar build web

```powershell
flutter build web
```

O resultado sera gerado em:

- `build/web`

## Como publicar no Firebase Hosting

1. Gerar a build web:

```powershell
flutter build web
```

2. Fazer o deploy:

```powershell
firebase deploy --only hosting
```

## Estrutura principal

```text
lib/
  app/
  core/
  features/
    auth/
    cart/
    catalog/
    favorites/
    orders/
assets/
.codex/
```

## Fluxo principal do app

1. Usuario cria conta ou faz login
2. Pesquisa roupas disponiveis
3. Favorita itens ou adiciona ao carrinho
4. Seleciona roupas para pedido
5. Informa CEP e endereco de entrega
6. Pedido e salvo no Firestore

## Comandos uteis

Rodar analise estatica:

```powershell
flutter analyze
```

Gerar build web:

```powershell
flutter build web
```

Publicar no Hosting:

```powershell
firebase deploy --only hosting
```
