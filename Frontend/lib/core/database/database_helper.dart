import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static const String _sqlCipherKeyStorageName = 'sqlcipher_db_key_v1';
  static Database? _database;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Obtém ou gera chave aleatória de 32 bytes (AES-256) no Keystore/SecureStorage.
  Future<String> _obterOuGerarChaveSqlCipher() async {
    try {
      final existente = await _secureStorage.read(key: _sqlCipherKeyStorageName);
      if (existente != null && existente.isNotEmpty) {
        return existente;
      }
      final rng = Random.secure();
      final bytes = List<int>.generate(32, (_) => rng.nextInt(256));
      final novaChave = base64Encode(bytes);
      await _secureStorage.write(key: _sqlCipherKeyStorageName, value: novaChave);
      return novaChave;
    } catch (e) {
      debugPrint('[DatabaseHelper] SecureStorage indisponível, usando fallback efêmero em memória: $e');
      final rng = Random.secure();
      return base64Encode(List<int>.generate(32, (_) => rng.nextInt(256)));
    }
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'software_brava_samu.db');
    final chaveSegura = await _obterOuGerarChaveSqlCipher();

    return await openDatabase(
      path,
      password: chaveSegura,
      version: 6,
      onCreate: (db, version) async {
        // Tabela de Fichas de Atendimento (Offline-first com sinais vitais estruturados)
        await db.execute('''
          CREATE TABLE fichas (
            id TEXT PRIMARY KEY,
            numeroOcorrencia TEXT,
            dataHora TEXT,
            pacienteNome TEXT,
            pacienteIdade INTEGER,
            pacienteDataNascimento TEXT,
            pacienteSexo TEXT,
            pacienteCpf TEXT,
            acompanhante TEXT,
            grauParentesco TEXT,
            telefoneContato TEXT,
            medicamentosUsoContinuo TEXT,
            alergias TEXT,
            observacoes TEXT,
            tipoOcorrencia TEXT,
            endereco TEXT,
            latitude REAL,
            longitude REAL,
            unidadeResponsavel TEXT,
            queixaPrincipal TEXT,
            condutaMedica TEXT,
            statusSincronizacao TEXT,
            tipoViatura TEXT,
            codigoTriagem TEXT,
            base TEXT,
            medicoResponsavel TEXT,
            tecnicoResponsavel TEXT,
            condutorSocorrista TEXT,
            horaAberturaChamado TEXT,
            horaSaidaBase TEXT,
            pressaoArterial TEXT,
            frequenciaCardiaca INTEGER,
            frequenciaRespiratoria INTEGER,
            saturacaoO2 INTEGER,
            glicemia INTEGER,
            temperatura REAL,
            escalaGlasgow INTEGER,
            aberturaOcular INTEGER,
            respostaVerbal INTEGER,
            respostaMotora INTEGER,
            avcSuspeito INTEGER,
            assimetriaFacial INTEGER,
            quedaBraco INTEGER,
            falaAnormal INTEGER,
            unidadeParada INTEGER,
            motivoUnidadeParada TEXT,
            pendenciaLocalizacao INTEGER
          )
        ''');

        // Tabela de Unidades Móveis
        await db.execute('''
          CREATE TABLE unidades (
            id TEXT PRIMARY KEY,
            codigo TEXT,
            placa TEXT,
            tipo TEXT,
            regiao TEXT,
            status TEXT
          )
        ''');

        // Tabela de Profissionais
        await db.execute('''
          CREATE TABLE profissionais (
            id TEXT PRIMARY KEY,
            nome TEXT,
            cpf TEXT,
            registroConselho TEXT,
            tipo TEXT,
            unidade TEXT,
            matricula TEXT,
            cargo TEXT,
            status TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        Future<void> executarAlter(String sql) async {
          try {
            await db.execute(sql);
            debugPrint('[DB MIGRATION SUCESSO] $sql');
          } catch (e) {
            debugPrint('[DB MIGRATION AVISO] Falha ao executar "$sql": $e');
          }
        }

        if (oldVersion < 2) {
          await executarAlter('ALTER TABLE fichas ADD COLUMN pacienteDataNascimento TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN pacienteCpf TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN grauParentesco TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN telefoneContato TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN medicamentosUsoContinuo TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN alergias TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN tipoViatura TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN codigoTriagem TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN base TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN medicoResponsavel TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN tecnicoResponsavel TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN condutorSocorrista TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN horaAberturaChamado TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN horaSaidaBase TEXT');
        }

        if (oldVersion < 3) {
          await executarAlter('ALTER TABLE fichas ADD COLUMN pressaoArterial TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN frequenciaCardiaca INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN frequenciaRespiratoria INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN saturacaoO2 INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN glicemia INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN temperatura REAL');
          await executarAlter('ALTER TABLE fichas ADD COLUMN escalaGlasgow INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN aberturaOcular INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN respostaVerbal INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN respostaMotora INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN avcSuspeito INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN assimetriaFacial INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN quedaBraco INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN falaAnormal INTEGER');
        }

        if (oldVersion < 4) {
          await executarAlter('ALTER TABLE fichas ADD COLUMN observacoes TEXT');
        }

        if (oldVersion < 5) {
          await executarAlter('ALTER TABLE profissionais ADD COLUMN cargo TEXT');
          await executarAlter('ALTER TABLE profissionais ADD COLUMN status TEXT');
        }

        if (oldVersion < 6) {
          await executarAlter('ALTER TABLE fichas ADD COLUMN unidadeParada INTEGER');
          await executarAlter('ALTER TABLE fichas ADD COLUMN motivoUnidadeParada TEXT');
          await executarAlter('ALTER TABLE fichas ADD COLUMN pendenciaLocalizacao INTEGER');
        }
      },
    );
  }
}
