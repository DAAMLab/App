import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CRUD Integrador Firebase',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const TaskListScreen(),
    );
  }
}

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {

  final CollectionReference tasks = FirebaseFirestore.instance.collection('tasks');

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  Future<void> _createOrUpdate([DocumentSnapshot? documentSnapshot]) async {
    String action = 'create';
    if (documentSnapshot != null) {
      action = 'update';
      _titleController.text = documentSnapshot['title'];
      _descController.text = documentSnapshot['description'];
    } else {
      _titleController.text = '';
      _descController.text = '';
    }

    await showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
     
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: FractionallySizedBox(
            heightFactor: 0.6,
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    action == 'create' ? 'Agregar Nueva Tarea' : 'Editar Tarea',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: 'Título', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(
                      controller: _descController,
                      decoration: const InputDecoration(labelText: 'Descripción', border: OutlineInputBorder())),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                    ),
                    child: Text(action == 'create' ? 'Agregar' : 'Actualizar'),
                    onPressed: () async {
                      if (_titleController.text.isNotEmpty) {
                        if (action == 'create') {
                          await tasks.add({
                            "title": _titleController.text,
                            "description": _descController.text,
                            "isDone": false,
                            "timestamp": Timestamp.now(),
                          });
                        } else {
                          await tasks.doc(documentSnapshot!.id).update({
                            "title": _titleController.text,
                            "description": _descController.text,
                          });
                        }
                        _titleController.text = '';
                        _descController.text = '';
                        Navigator.of(context).pop();
                      }
                    },
                  )
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _toggleDone(DocumentSnapshot documentSnapshot, bool? newValue) async {
    await tasks.doc(documentSnapshot.id).update({'isDone': newValue});
  }

  Future<void> _delete(String taskId) async {
    await tasks.doc(taskId).delete();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tarea eliminada correctamente')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text('CRUD Tareas Firebase'),
          centerTitle: true,
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white),
      body: StreamBuilder(
        stream: tasks.orderBy('timestamp', descending: true).snapshots(), 
        builder: (context, AsyncSnapshot<QuerySnapshot> streamSnapshot) {
          if (streamSnapshot.hasError) {
            return Center(child: Text('Error al cargar datos: ${streamSnapshot.error}'));
          }
          if (streamSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (streamSnapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('Lista de tareas vacía. Agrega una con el botón "+".'),
            );
          }

          return ListView.builder(
            itemCount: streamSnapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final DocumentSnapshot documentSnapshot = streamSnapshot.data!.docs[index];
              final isDone = documentSnapshot['isDone'] ?? false;
              
              return Card(
                elevation: 4,
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: ListTile(
                  leading: Checkbox(
                    value: isDone,
                    onChanged: (newValue) => _toggleDone(documentSnapshot, newValue),
                    activeColor: Colors.deepPurple,
                  ),
                  title: Text(
                    documentSnapshot['title'],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isDone ? TextDecoration.lineThrough : TextDecoration.none,
                      color: isDone ? Colors.grey : Colors.black,
                    ),
                  ),
                  subtitle: Text(
                    documentSnapshot['description'],
                    style: TextStyle(
                      decoration: isDone ? TextDecoration.lineThrough : TextDecoration.none,
                      color: isDone ? Colors.grey : Colors.black54,
                    ),
                  ),
                  trailing: SizedBox(
                    width: 100,
                    child: Row(
                      children: [
                        IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blueAccent),
                            onPressed: () => _createOrUpdate(documentSnapshot)),
                        IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _delete(documentSnapshot.id)),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createOrUpdate(), 
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}