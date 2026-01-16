//
//  ContentView.swift
//  notes
//
//  Created by Jean-Philippe Deis Nuel on 16/01/2026.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Note.timestamp, order: .reverse) private var notes: [Note]
    @State private var navigationPath = NavigationPath()
    @State private var searchText = ""

    var filteredNotes: [Note] {
        if searchText.isEmpty {
            return notes
        } else {
            return notes.filter { note in
                // Recherche dans tous les éléments de la note (texte et checkboxes)
                note.items.contains { item in
                    item.content.localizedCaseInsensitiveContains(searchText)
                }
            }
        }
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack(alignment: .bottom) {
                // La liste des notes
                List {
                    ForEach(filteredNotes) { note in
                        NavigationLink(value: note) {
                            VStack(alignment: .leading) {
                                // On utilise le premier élément non vide comme titre
                                Text(note.items.first(where: { !$0.content.trimmingCharacters(in: .whitespaces).isEmpty })?.content ?? "Nouvelle note")
                                    .font(.headline)
                                    .lineLimit(1)
                                
                                Text(note.timestamp, format: Date.FormatStyle(date: .numeric, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete(perform: deleteItems)
                }
                .searchable(text: $searchText, prompt: "Rechercher une note")
                
                // Le bouton flottant (FAB)
                Button(action: addItemAndEdit) {
                    Image(systemName: "plus")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 70, height: 70)
                        .background(Color.blue)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 3)
                }
                .padding(.bottom, 20)
            }
            .navigationTitle("Mes Notes")
            .navigationDestination(for: Note.self) { note in
                NoteDetailView(note: note)
            }
        }
    }

    private func addItemAndEdit() {
        let newNote = Note(title: "", content: "")
        modelContext.insert(newNote)
        // Navigation immédiate sans animation superflue de la liste
        navigationPath.append(newNote)
    }

    private func deleteItems(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(notes[index])
            }
        }
    }
}

struct NoteDetailView: View {
    @Bindable var note: Note
    @FocusState private var focusedField: String?
    
    var body: some View {
        ScrollViewReader { proxy in
            List {
                ForEach(note.items, id: \.uuid) { item in
                    ChecklistRowView(item: item, onSubmit: {
                        handleEnter(for: item)
                    })
                    .focused($focusedField, equals: item.uuid.uuidString)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 10))
                    .id(item.uuid.uuidString)
                }
                .onDelete(perform: deleteItems)
                
                // Zone de détection de clic étendue en bas de la note
                Color.clear
                    .frame(height: 500)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if let last = note.items.last {
                            focusedField = last.uuid.uuidString
                        }
                    }
            }
            .listStyle(.plain)
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if note.items.isEmpty {
                    let newItem = ChecklistItem(content: "", isCheckbox: false)
                    note.items.append(newItem)
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Button(action: {
                        toggleCheckboxForFocused()
                    }) {
                        Image(systemName: "checkmark.circle.badge.plus")
                            .font(.title2)
                    }
                    Spacer()
                }
                
                ToolbarItemGroup(placement: .bottomBar) {
                    Button(action: {
                        // If nothing focused, add at end
                        addItem(atEnd: true, isCheckbox: true)
                    }) {
                        Image(systemName: "checkmark.circle.badge.plus")
                            .font(.title2)
                    }
                    Spacer()
                }
            }
        }
    }
    
    private func handleEnter(for item: ChecklistItem) {
        // If it's a checkbox and empty, convert to text
        if item.isCheckbox && item.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            withAnimation {
                item.isCheckbox = false
            }
            return
        }
        
        // Otherwise, insert new item
        addItem(after: item)
    }
    
    private func addItem(after item: ChecklistItem) {
        guard let index = note.items.firstIndex(of: item) else { return }
        
        let newItem = ChecklistItem(content: "", isCheckbox: item.isCheckbox)
        
        withAnimation {
            if index + 1 < note.items.count {
                note.items.insert(newItem, at: index + 1)
            } else {
                note.items.append(newItem)
            }
        }
        
        // Focus new item
        // Slight delay to allow List to update
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            focusedField = newItem.uuid.uuidString
        }
    }
    
    private func addItem(atEnd: Bool = false, isCheckbox: Bool = false) {
        let newItem = ChecklistItem(content: "", isCheckbox: isCheckbox)
        withAnimation {
            note.items.append(newItem)
        }
        // Focus new item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            focusedField = newItem.uuid.uuidString
        }
    }
    
    private func toggleCheckboxForFocused() {
        if let idString = focusedField,
           let item = note.items.first(where: { $0.uuid.uuidString == idString }) {
            withAnimation {
                item.isCheckbox.toggle()
            }
        } else {
            addItem(atEnd: true, isCheckbox: true)
        }
    }
    
    private func deleteItems(offsets: IndexSet) {
        withAnimation {
            note.items.remove(atOffsets: offsets)
        }
    }
}

struct ChecklistRowView: View {
    @Bindable var item: ChecklistItem
    var onSubmit: () -> Void = {}
    
    var body: some View {
        HStack(alignment: .top) {
            if item.isCheckbox {
                Button(action: { item.isChecked.toggle() }) {
                    Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(item.isChecked ? .accentColor : .secondary)
                        .font(.title3)
                        .padding(.top, 2)
                }
                .buttonStyle(.plain)
                
                TextField("Tâche", text: $item.content)
                    .font(.body)
                    .submitLabel(.return)
                    .onSubmit(onSubmit)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                TextField("Note", text: $item.content, axis: .vertical)
                    .font(.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Note.self, inMemory: true)
}
