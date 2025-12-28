import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'loginScreen.dart';

// ✅ Database Service
class DatabaseService {
  Future addTask(Map<String, dynamic> taskData, String category) async {
    return await FirebaseFirestore.instance.collection(category).add(taskData);
  }

  Stream<QuerySnapshot> getTask(String category) {
    return FirebaseFirestore.instance
        .collection(category)
        .orderBy("time", descending: true)
        .snapshots();
  }

  Future updateTask(String category, String docId, Map<String, dynamic> data) async {
    return await FirebaseFirestore.instance.collection(category).doc(docId).update(data);
  }

  Future deleteTask(String category, String docId) async {
    return await FirebaseFirestore.instance.collection(category).doc(docId).delete();
  }
}

// ✅ Homescreen
class Homescreen extends StatefulWidget {
  const Homescreen({super.key});

  @override
  State<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends State<Homescreen> {
  bool Personal = true, College = false, Office = false;
  TextEditingController todoController = TextEditingController();
  Stream<QuerySnapshot>? todoStream;

  @override
  void initState() {
    super.initState();
    getOnTheLoad();
  }

  getOnTheLoad() {
    String category = Personal ? "Personal" : College ? "College" : "Office";
    todoStream = DatabaseService().getTask(category);
    setState(() {});
  }

  Widget getWork() {
    return StreamBuilder<QuerySnapshot>(
      stream: todoStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty) return const Center(child: Text("No tasks yet"));

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var ds = snapshot.data!.docs[index];
            var data = ds.data() as Map<String, dynamic>;
            bool completed = data.containsKey("completed") ? data["completed"] : false;

            Timestamp? timestamp = data["time"];
            String formattedTime = timestamp != null
                ? DateTime.fromMillisecondsSinceEpoch(timestamp.millisecondsSinceEpoch)
                    .toString()
                    .substring(0, 16)
                : "Unknown time";

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              child: ListTile(
                leading: Checkbox(
                  value: completed,
                  onChanged: (val) {
                    String category = Personal ? "Personal" : College ? "College" : "Office";
                    DatabaseService().updateTask(category, ds.id, {"completed": val ?? false});
                  },
                ),
                title: Text(
                  data["work"],
                  style: TextStyle(
                    fontSize: 18,
                    decoration: completed ? TextDecoration.lineThrough : TextDecoration.none,
                  ),
                ),
                subtitle: Text(
                  "Added: $formattedTime",
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blueAccent),
                      onPressed: () {
                        editTaskDialog(data["work"], ds.id);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.redAccent),
                      onPressed: () {
                        deleteTaskDialog(ds.id);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void editTaskDialog(String oldTask, String docId) {
    TextEditingController editController = TextEditingController(text: oldTask);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Task"),
        content: TextField(controller: editController, decoration: const InputDecoration(hintText: "Update your task")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.greenAccent),
            onPressed: () {
              String category = Personal ? "Personal" : College ? "College" : "Office";
              DatabaseService().updateTask(category, docId, {"work": editController.text});
              Navigator.pop(context);
              getOnTheLoad();
            },
            child: const Text("Update", style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  void deleteTaskDialog(String docId) {
    String category = Personal ? "Personal" : College ? "College" : "Office";

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Task"),
        content: const Text("Are you sure you want to delete this task?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              await DatabaseService().deleteTask(category, docId);
              Navigator.pop(context);
              getOnTheLoad();
            },
            child: const Text("Delete", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void openBox() {
    todoController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(onTap: () => Navigator.pop(context), child: const Icon(Icons.cancel)),
                  const SizedBox(width: 40),
                  const Text("Add ToDo Task", style: TextStyle(color: Colors.black, fontSize: 20)),
                ],
              ),
              const SizedBox(height: 20),
              const Text("Enter Task"),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 1.5)),
                child: TextField(controller: todoController, decoration: const InputDecoration(border: InputBorder.none, hintText: "Enter the Task")),
              ),
              const SizedBox(height: 20),
              Center(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.greenAccent),
                  onPressed: () {
                    String category = Personal ? "Personal" : College ? "College" : "Office";
                    Map<String, dynamic> taskData = {"work": todoController.text, "completed": false, "time": FieldValue.serverTimestamp()};
                    DatabaseService().addTask(taskData, category);
                    Navigator.pop(context);
                    getOnTheLoad();
                  },
                  child: const Text("Add", style: TextStyle(color: Colors.black)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget tabButton(String text, bool selected, VoidCallback onTap) {
    return selected
        ? Material(
            elevation: 5,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(color: Colors.greenAccent.shade200, borderRadius: BorderRadius.circular(20)),
              child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          )
        : GestureDetector(onTap: onTap, child: Text(text, style: const TextStyle(fontSize: 18)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("ToDo App"),
        backgroundColor: Colors.greenAccent.shade400,
        actions: [
          IconButton(
              icon: const Icon(Icons.logout, color: Colors.black),
              onPressed: () {
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
              }),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.greenAccent.shade400,
        onPressed: openBox,
        child: const Icon(Icons.add, color: Colors.white, size: 35),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          const Padding(padding: EdgeInsets.only(left: 20), child: Text("Hello, SM 👋", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
          const Padding(padding: EdgeInsets.only(left: 20, top: 6), child: Text("Let's the work begin!", style: TextStyle(fontSize: 18, color: Colors.black54))),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              tabButton("Personal", Personal, () {
                setState(() {
                  Personal = true;
                  College = false;
                  Office = false;
                  getOnTheLoad();
                });
              }),
              tabButton("College", College, () {
                setState(() {
                  Personal = false;
                  College = true;
                  Office = false;
                  getOnTheLoad();
                });
              }),
              tabButton("Office", Office, () {
                setState(() {
                  Personal = false;
                  College = false;
                  Office = true;
                  getOnTheLoad();
                });
              }),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(child: getWork()),
        ],
      ),
    );
  }
}
