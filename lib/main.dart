import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import 'package:equatable/equatable.dart';

// -----------------------------
// Repo: AuthRepository (fake)
// -----------------------------
class AuthRepository {
  Future<bool> login(String email, String password) async {
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }
}

// -----------------------------
// Picsum Repository
// -----------------------------
class PicsumImage {
  final String id;
  final String author;
  final String downloadUrl;
  final int width;
  final int height;
  String? title;       // Added for manual title
  String? description; // Added for manual description

  PicsumImage({
    required this.id,
    required this.author,
    required this.downloadUrl,
    required this.width,
    required this.height,
    this.title,
    this.description,
  });

  factory PicsumImage.fromJson(Map<String, dynamic> json) => PicsumImage(
    id: json['id'],
    author: json['author'],
    downloadUrl: json['download_url'],
    width: json['width'],
    height: json['height'],
  );
}

class PicsumRepository {
  final http.Client client;
  PicsumRepository({http.Client? client}) : client = client ?? http.Client();

  Future<List<PicsumImage>> fetchImages({int limit = 10}) async {
    final uri = Uri.parse('https://picsum.photos/v2/list?limit=$limit');
    final res = await client.get(uri);
    if (res.statusCode != 200) throw Exception('Failed to load images');
    final List<dynamic> list = jsonDecode(res.body);
    return list.map((e) => PicsumImage.fromJson(e)).toList();
  }
}

// -----------------------------
// Login Bloc
// -----------------------------
abstract class LoginEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class EmailChanged extends LoginEvent {
  final String email;
  EmailChanged(this.email);
  @override
  List<Object?> get props => [email];
}

class PasswordChanged extends LoginEvent {
  final String password;
  PasswordChanged(this.password);
  @override
  List<Object?> get props => [password];
}

class LoginSubmitted extends LoginEvent {}

class LoginState extends Equatable {
  final String email;
  final String password;
  final bool isSubmitting;
  final bool isSuccess;
  final bool isFailure;

  const LoginState({
    required this.email,
    required this.password,
    required this.isSubmitting,
    required this.isSuccess,
    required this.isFailure,
  });

  factory LoginState.initial() => const LoginState(
    email: '',
    password: '',
    isSubmitting: false,
    isSuccess: false,
    isFailure: false,
  );

  LoginState copyWith({
    String? email,
    String? password,
    bool? isSubmitting,
    bool? isSuccess,
    bool? isFailure,
  }) {
    return LoginState(
      email: email ?? this.email,
      password: password ?? this.password,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      isFailure: isFailure ?? this.isFailure,
    );
  }

  @override
  List<Object?> get props =>
      [email, password, isSubmitting, isSuccess, isFailure];
}

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final AuthRepository authRepository;
  LoginBloc({required this.authRepository}) : super(LoginState.initial()) {
    on<EmailChanged>((e, emit) => emit(state.copyWith(email: e.email)));
    on<PasswordChanged>((e, emit) => emit(state.copyWith(password: e.password)));
    on<LoginSubmitted>(_onSubmitted);
  }

  static final RegExp _emailRegExp = RegExp(
    r"^[a-zA-Z0-9.!#%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$",
  );

  static final RegExp _passwordRegExp = RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,}$');

  bool isEmailValid(String email) => _emailRegExp.hasMatch(email);
  bool isPasswordValid(String password) =>
      _passwordRegExp.hasMatch(password);

  Future<void> _onSubmitted(
      LoginSubmitted event, Emitter<LoginState> emit) async {
    final email = state.email.trim();
    final password = state.password;
    if (!isEmailValid(email) || !isPasswordValid(password)) {
      emit(state.copyWith(isFailure: true));
      await Future.delayed(const Duration(milliseconds: 300));
      emit(state.copyWith(isFailure: false));
      return;
    }

    emit(state.copyWith(isSubmitting: true));
    try {
      final success = await authRepository.login(email, password);
      if (success) {
        emit(state.copyWith(isSubmitting: false, isSuccess: true));
      } else {
        emit(state.copyWith(isSubmitting: false, isFailure: true));
        await Future.delayed(const Duration(milliseconds: 300));
        emit(state.copyWith(isFailure: false));
      }
    } catch (e) {
      emit(state.copyWith(isSubmitting: false, isFailure: true));
      await Future.delayed(const Duration(milliseconds: 300));
      emit(state.copyWith(isFailure: false));
    }
  }
}

// -----------------------------
// Picsum Bloc
// -----------------------------
abstract class PicsumEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadPicsum extends PicsumEvent {}

abstract class PicsumState extends Equatable {
  @override
  List<Object?> get props => [];
}

class PicsumInitial extends PicsumState {}

class PicsumLoading extends PicsumState {}

class PicsumLoaded extends PicsumState {
  final List<PicsumImage> images;
  PicsumLoaded(this.images);
  @override
  List<Object?> get props => [images];
}

class PicsumError extends PicsumState {
  final String message;
  PicsumError(this.message);
  @override
  List<Object?> get props => [message];
}

class PicsumBloc extends Bloc<PicsumEvent, PicsumState> {
  final PicsumRepository repo;
  PicsumBloc({required this.repo}) : super(PicsumInitial()) {
    on<LoadPicsum>(_onLoad);
  }

  Future<void> _onLoad(LoadPicsum event, Emitter<PicsumState> emit) async {
    emit(PicsumLoading());
    try {
      final imgs = await repo.fetchImages(limit: 10);

      // Manual titles & descriptions
      final manualTitles = [
        {'title': 'Work and Coffee: A Minimalist Workspace', 'desc': 'A sleek silver MacBook Air sits open on a wooden outdoor table, accompanied by a smartphone, notebook, pen, and a cup of coffee on a saucer. The scene captures a calm and productive atmosphere, perfect for remote work or creative thinking.'},
        {'title': 'Focused Work at an Outdoor Cafe', 'desc': 'A person types on a MacBook Air while seated at a wooden outdoor table, accompanied by a smartphone, notebook, pen, and a cup of coffee. The scene captures a productive and relaxed work atmosphere, blending technology with the calmness of an open-air setting.'},
        {'title': 'Morning Productivity Setup', 'desc': 'A MacBook Air rests on a wooden table alongside an open notebook with a pen, a smartphone, and a cup of coffee on a saucer with a spoon. The warm, inviting scene evokes a sense of focus and inspiration, ideal for planning, writing, or working in a cozy café atmosphere.'},
        {'title': 'Switching Between Devices', 'desc': 'A person holds a smartphone while seated at a wooden table with a MacBook Air, a notebook with a pen, and a cup of coffee. The scene portrays a modern multitasking workflow, seamlessly balancing work between mobile and laptop in a relaxed setting.'},
        {'title': 'Planning and Productivity', 'desc': 'A close-up of a person writing in a notebook with a pen while working at a wooden table. A blurred laptop, smartphone, and coffee cup are in the background, conveying a focused and organized work environment ideal for brainstorming or planning tasks.'},
        {'title': 'Typing in a Tranquil Workspace', 'desc': 'A person works on a MacBook Air at a wooden outdoor table, with a smartphone, notebook, and pen neatly placed nearby. A cup of coffee sits to the side, creating a relaxed yet productive atmosphere perfect for focused tasks.'},
        {'title': 'Minimalist Outdoor Workspace', 'desc': 'A sleek MacBook Air sits on a wooden table next to a glass of water, smartphone, and closed notebook. The warm, blurred background and natural light create a serene, distraction-free setting perfect for creative work or remote productivity.'},
        {'title': 'Collaborative Meeting Over Coffee', 'desc': 'Two people sit at a wooden table, one jotting notes in a small notebook while the other engages in conversation. A leather bag, smartphones, tablet, cup of coffee, and glass of water rest on the table, creating a warm, casual atmosphere perfect for brainstorming or informal meetings.'},
        {'title': 'Workspace Essentials', 'desc': 'A clean, minimal workspace with a MacBook Air at the center, flanked by a smartphone, a notebook with handwritten sketches and notes, and a cup of espresso on a patterned saucer. The wooden table adds a warm, rustic touch, blending productivity with comfort.'},
        {'title': 'Organized Minimalist Desk', 'desc': 'A MacBook Air is centered on a wooden table, accompanied by a glass of water on the left and a notebook with sketches and handwritten notes on the right, topped with a smartphone. The clean layout and warm wood tones create a calm, focused workspace atmosphere.'},
      ];

      for (int i = 0; i < imgs.length && i < manualTitles.length; i++) {
        imgs[i].title = manualTitles[i]['title'];
        imgs[i].description = manualTitles[i]['desc'];
      }

      emit(PicsumLoaded(imgs));
    } catch (e) {
      emit(PicsumError(e.toString()));
    }
  }
}

// -----------------------------
// UI
// -----------------------------
void main() {
  runApp(App());
}

class App extends StatelessWidget {
  App({Key? key}) : super(key: key);
  final authRepo = AuthRepository();
  final picsumRepo = PicsumRepository();

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: authRepo),
        RepositoryProvider.value(value: picsumRepo),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => LoginBloc(authRepository: authRepo)),
          BlocProvider(create: (_) => PicsumBloc(repo: picsumRepo)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Picsum Bloc App',
          theme: ThemeData(
            textTheme: GoogleFonts.montserratTextTheme(),
            primarySwatch: Colors.blue,
          ),
          home: LoginScreen(),
        ),
      ),
    );
  }
}

class LoginScreen extends StatelessWidget {
  LoginScreen({Key? key}) : super(key: key);
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LoginBloc>();
    return Scaffold(
      appBar: AppBar(
        title: Text('Login',
            style: GoogleFonts.montserrat(
                fontWeight: FontWeight.w600, fontSize: 20, color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.blueAccent,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock_outline, size: 64, color: Colors.blueAccent),
              const SizedBox(height: 20),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  labelStyle: GoogleFonts.montserrat(fontSize: 14),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
                onChanged: (v) => bloc.add(EmailChanged(v)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  labelStyle: GoogleFonts.montserrat(fontSize: 14),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
                onChanged: (v) => bloc.add(PasswordChanged(v)),
              ),
              const SizedBox(height: 24),
              BlocConsumer<LoginBloc, LoginState>(
                listener: (context, state) {
                  if (state.isSuccess) {
                    Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => HomeScreen()));
                  }
                  if (state.isFailure) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                        const Text('Validation failed. Check inputs.'),
                        backgroundColor: Colors.redAccent,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  }
                },
                builder: (context, state) {
                  return ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: Colors.blueAccent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: state.isSubmitting
                        ? null
                        : () => bloc.add(LoginSubmitted()),
                    child: state.isSubmitting
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                        : Text('Submit',
                        style: GoogleFonts.montserrat(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: Colors.white)),
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Password must be at least 8 characters and contain uppercase, lowercase, number and symbol.',
                style: GoogleFonts.montserrat(
                    fontSize: 12, color: Colors.black54),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    context.read<PicsumBloc>().add(LoadPicsum());
    return Scaffold(
      appBar: AppBar(
        title: Text('Picsum Images',
            style: GoogleFonts.montserrat(
                fontWeight: FontWeight.w600, fontSize: 20, color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.blueAccent,
        elevation: 0,
      ),
      body: SafeArea(
        child: BlocBuilder<PicsumBloc, PicsumState>(
          builder: (context, state) {
            if (state is PicsumLoading || state is PicsumInitial) {
              return const Center(child: CircularProgressIndicator());
            } else if (state is PicsumError) {
              return Center(
                  child: Text('Error: ${state.message}',
                      style: GoogleFonts.montserrat(
                          color: Colors.redAccent, fontSize: 16)));
            } else if (state is PicsumLoaded) {
              final images = state.images;
              return ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 12),
                itemCount: images.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final img = images[index];
                  final screenWidth = MediaQuery.of(context).size.width;
                  final aspect = img.height == 0
                      ? 16 / 9
                      : img.width == 0
                      ? 1.0
                      : img.height / img.width;
                  final height = screenWidth * aspect;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: screenWidth,
                          height: height,
                          child: Image.network(
                            img.downloadUrl + '?w=${screenWidth.toInt()}',
                            fit: BoxFit.cover,
                            width: double.infinity,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(img.title ?? 'No Title',
                            style: GoogleFonts.montserrat(
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                                fontSize: 16)),
                        const SizedBox(height: 4),
                        Text(img.description ?? '',
                            style: GoogleFonts.montserrat(
                                fontWeight: FontWeight.w400,
                                color: Colors.grey[700],
                                fontSize: 14),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  );
                },
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
