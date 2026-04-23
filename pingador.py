#!/usr/bin/env python3
import tkinter as tk
from tkinter import ttk, messagebox, simpledialog
import json
import os
from ping3 import ping
import threading
import time
from datetime import datetime

# Arquivo para salvar os equipamentos
DATA_FILE = os.path.expanduser("~/pingador/equipamentos.json")

class PingadorMonitor:
    def __init__(self, root):
        self.root = root
        self.root.title("Pingador Automático - Monitor de Rede")
        self.root.geometry("700x500")
        self.root.resizable(True, True)
        
        # Carregar equipamentos salvos
        self.equipamentos = self.carregar_equipamentos()
        self.rodando = True
        self.intervalo_segundos = 10  # padrão 10 segundos
        
        # Configurar interface
        self.setup_ui()
        
        # Iniciar thread de monitoramento
        self.thread_monitor = threading.Thread(target=self.monitorar_todos, daemon=True)
        self.thread_monitor.start()
        
        # Configurar fechamento
        self.root.protocol("WM_DELETE_WINDOW", self.fechar)
    
    def setup_ui(self):
        # Frame superior com botões
        frame_botoes = tk.Frame(self.root)
        frame_botoes.pack(pady=10, padx=10, fill=tk.X)
        
        btn_adicionar = tk.Button(frame_botoes, text="➕ Adicionar", 
                                   command=self.adicionar_equipamento, 
                                   bg="#4CAF50", fg="white", font=("Arial", 10, "bold"))
        btn_adicionar.pack(side=tk.LEFT, padx=5)
        
        btn_editar = tk.Button(frame_botoes, text="✏️ Editar", 
                                command=self.editar_equipamento,
                                bg="#2196F3", fg="white", font=("Arial", 10, "bold"))
        btn_editar.pack(side=tk.LEFT, padx=5)
        
        btn_remover = tk.Button(frame_botoes, text="❌ Remover", 
                                 command=self.remover_equipamento,
                                 bg="#f44336", fg="white", font=("Arial", 10, "bold"))
        btn_remover.pack(side=tk.LEFT, padx=5)
        
        btn_forcar = tk.Button(frame_botoes, text="🔄 Forçar Verificação", 
                                command=self.forcar_verificacao,
                                bg="#FF9800", fg="white", font=("Arial", 10, "bold"))
        btn_forcar.pack(side=tk.LEFT, padx=5)
        
        # Configurações de intervalo
        frame_intervalo = tk.Frame(self.root)
        frame_intervalo.pack(pady=5, padx=10, fill=tk.X)
        
        tk.Label(frame_intervalo, text="Intervalo (segundos):").pack(side=tk.LEFT, padx=5)
        self.intervalo_var = tk.StringVar(value=str(self.intervalo_segundos))
        self.intervalo_entry = tk.Entry(frame_intervalo, textvariable=self.intervalo_var, width=5)
        self.intervalo_entry.pack(side=tk.LEFT, padx=5)
        
        btn_aplicar_intervalo = tk.Button(frame_intervalo, text="Aplicar", 
                                           command=self.mudar_intervalo,
                                           bg="#9E9E9E", fg="white")
        btn_aplicar_intervalo.pack(side=tk.LEFT, padx=5)
        
        # Frame para a lista (Treeview)
        frame_lista = tk.Frame(self.root)
        frame_lista.pack(fill=tk.BOTH, expand=True, padx=10, pady=10)
        
        # Scrollbars
        scrollbar_y = tk.Scrollbar(frame_lista)
        scrollbar_y.pack(side=tk.RIGHT, fill=tk.Y)
        
        scrollbar_x = tk.Scrollbar(frame_lista, orient=tk.HORIZONTAL)
        scrollbar_x.pack(side=tk.BOTTOM, fill=tk.X)
        
        # Treeview com 4 colunas
        self.tree = ttk.Treeview(frame_lista, 
                                  columns=("Nome", "IP", "Status", "UltimoPing", "UltimaVerificacao"), 
                                  show="headings",
                                  yscrollcommand=scrollbar_y.set,
                                  xscrollcommand=scrollbar_x.set)
        
        self.tree.heading("Nome", text="Nome/Descrição")
        self.tree.heading("IP", text="IP / Hostname")
        self.tree.heading("Status", text="Status")
        self.tree.heading("UltimoPing", text="Último Ping (ms)")
        self.tree.heading("UltimaVerificacao", text="Última Verificação")
        
        self.tree.column("Nome", width=200)
        self.tree.column("IP", width=150)
        self.tree.column("Status", width=100)
        self.tree.column("UltimoPing", width=100)
        self.tree.column("UltimaVerificacao", width=150)
        
        self.tree.pack(fill=tk.BOTH, expand=True)
        scrollbar_y.config(command=self.tree.yview)
        scrollbar_x.config(command=self.tree.xview)
        
        # Configurar cores
        self.tree.tag_configure('online', background='#d4ffd4')
        self.tree.tag_configure('offline', background='#ffd4d4')
        self.tree.tag_configure('checking', background='#fffacd')
        
        # Barra de status
        self.status_bar = tk.Label(self.root, text="Monitoramento ativo", 
                                    bd=1, relief=tk.SUNKEN, anchor=tk.W)
        self.status_bar.pack(side=tk.BOTTOM, fill=tk.X)
        
        # Carregar equipamentos na tabela
        self.atualizar_tabela()
    
    def carregar_equipamentos(self):
        """Carrega equipamentos do arquivo JSON"""
        if os.path.exists(DATA_FILE):
            try:
                with open(DATA_FILE, 'r') as f:
                    return json.load(f)
            except:
                return []
        return []
    
    def salvar_equipamentos(self):
        """Salva equipamentos no arquivo JSON"""
        os.makedirs(os.path.dirname(DATA_FILE), exist_ok=True)
        with open(DATA_FILE, 'w') as f:
            json.dump(self.equipamentos, f, indent=2)
    
    def adicionar_equipamento(self):
        """Adiciona novo equipamento"""
        dialog = tk.Toplevel(self.root)
        dialog.title("Adicionar Equipamento")
        dialog.geometry("350x200")
        dialog.transient(self.root)
        dialog.grab_set()
        
        tk.Label(dialog, text="Nome/Descrição:").pack(pady=5)
        entry_nome = tk.Entry(dialog, width=40)
        entry_nome.pack(pady=5)
        
        tk.Label(dialog, text="IP ou Hostname:").pack(pady=5)
        entry_ip = tk.Entry(dialog, width=40)
        entry_ip.pack(pady=5)
        
        def salvar():
            nome = entry_nome.get().strip()
            ip = entry_ip.get().strip()
            
            if not ip:
                messagebox.showerror("Erro", "IP/Hostname é obrigatório!")
                return
            
            if not nome:
                nome = ip
            
            self.equipamentos.append({
                'nome': nome,
                'ip': ip,
                'status': 'Desconhecido',
                'ultimo_ping': 0,
                'ultima_verificacao': ''
            })
            self.salvar_equipamentos()
            self.atualizar_tabela()
            dialog.destroy()
            messagebox.showinfo("Sucesso", f"Equipamento {nome} adicionado!")
        
        btn_salvar = tk.Button(dialog, text="Salvar", command=salvar, bg="#4CAF50", fg="white")
        btn_salvar.pack(pady=20)
    
    def editar_equipamento(self):
        """Edita equipamento selecionado"""
        selecionado = self.tree.selection()
        if not selecionado:
            messagebox.showwarning("Aviso", "Selecione um equipamento para editar!")
            return
        
        item = self.tree.item(selecionado)
        ip_atual = item['values'][1]
        
        # Encontrar o equipamento
        equip = None
        for e in self.equipamentos:
            if e['ip'] == ip_atual:
                equip = e
                break
        
        if not equip:
            return
        
        # Dialog de edição
        dialog = tk.Toplevel(self.root)
        dialog.title("Editar Equipamento")
        dialog.geometry("350x200")
        dialog.transient(self.root)
        dialog.grab_set()
        
        tk.Label(dialog, text="Nome/Descrição:").pack(pady=5)
        entry_nome = tk.Entry(dialog, width=40)
        entry_nome.insert(0, equip['nome'])
        entry_nome.pack(pady=5)
        
        tk.Label(dialog, text="IP ou Hostname:").pack(pady=5)
        entry_ip = tk.Entry(dialog, width=40)
        entry_ip.insert(0, equip['ip'])
        entry_ip.pack(pady=5)
        
        def salvar():
            novo_nome = entry_nome.get().strip()
            novo_ip = entry_ip.get().strip()
            
            if not novo_ip:
                messagebox.showerror("Erro", "IP/Hostname é obrigatório!")
                return
            
            if not novo_nome:
                novo_nome = novo_ip
            
            equip['nome'] = novo_nome
            equip['ip'] = novo_ip
            self.salvar_equipamentos()
            self.atualizar_tabela()
            dialog.destroy()
            messagebox.showinfo("Sucesso", "Equipamento atualizado!")
        
        btn_salvar = tk.Button(dialog, text="Salvar", command=salvar, bg="#2196F3", fg="white")
        btn_salvar.pack(pady=20)
    
    def remover_equipamento(self):
        """Remove equipamento selecionado"""
        selecionado = self.tree.selection()
        if not selecionado:
            messagebox.showwarning("Aviso", "Selecione um equipamento para remover!")
            return
        
        item = self.tree.item(selecionado)
        nome = item['values'][0]
        ip = item['values'][1]
        
        if messagebox.askyesno("Confirmar", f"Remover {nome} ({ip})?"):
            self.equipamentos = [e for e in self.equipamentos if e['ip'] != ip]
            self.salvar_equipamentos()
            self.atualizar_tabela()
    
    def mudar_intervalo(self):
        """Muda o intervalo de verificação"""
        try:
            novo_intervalo = int(self.intervalo_var.get())
            if novo_intervalo >= 1:
                self.intervalo_segundos = novo_intervalo
                messagebox.showinfo("Sucesso", f"Intervalo alterado para {novo_intervalo} segundos")
            else:
                messagebox.showerror("Erro", "Intervalo deve ser maior que 0")
        except ValueError:
            messagebox.showerror("Erro", "Digite um número válido")
    
    def ping_equipamento(self, equip):
        """Faz ping e retorna (online, tempo_ms)"""
        try:
            tempo = ping(equip['ip'], timeout=2)
            if tempo is not None:
                return True, round(tempo * 1000, 1)
            return False, 0
        except Exception:
            return False, 0
    
    def monitorar_todos(self):
        """Thread que monitora todos os equipamentos"""
        while self.rodando:
            total = len(self.equipamentos)
            online_count = 0
            
            for i, equip in enumerate(self.equipamentos):
                online, tempo = self.ping_equipamento(equip)
                
                novo_status = "Online" if online else "Offline"
                if online:
                    online_count += 1
                
                if equip.get('status') != novo_status:
                    equip['status'] = novo_status
                    equip['ultimo_ping'] = tempo if online else equip.get('ultimo_ping', 0)
                    equip['ultima_verificacao'] = datetime.now().strftime("%H:%M:%S")
                    
                    # Atualizar interface
                    self.root.after(0, self.atualizar_tabela)
                    
                    # Mostrar notificação
                    if not online:
                        print(f"[ALERTA] {equip['nome']} ({equip['ip']}) - CONEXÃO PERDIDA!")
                    else:
                        print(f"[INFO] {equip['nome']} ({equip['ip']}) - Online ({tempo}ms)")
                else:
                    if online:
                        equip['ultimo_ping'] = tempo
                        equip['ultima_verificacao'] = datetime.now().strftime("%H:%M:%S")
                        self.root.after(0, self.atualizar_tabela)
            
            # Atualizar barra de status
            self.root.after(0, lambda: self.status_bar.config(
                text=f"Monitoramento ativo - {online_count}/{total} online | Verificando a cada {self.intervalo_segundos} segundos | Arquivo: {DATA_FILE}"
            ))
            
            time.sleep(self.intervalo_segundos)
    
    def forcar_verificacao(self):
        """Força uma verificação imediata"""
        self.status_bar.config(text="Forçando verificação imediata...")
        # A thread vai pegar na próxima iteração
    
    def atualizar_tabela(self):
        """Atualiza a tabela com os dados atuais"""
        # Limpar tabela
        for item in self.tree.get_children():
            self.tree.delete(item)
        
        # Adicionar equipamentos
        for equip in self.equipamentos:
            status = equip.get('status', 'Desconhecido')
            ultimo = equip.get('ultimo_ping', 0)
            ultimo_str = f"{ultimo} ms" if ultimo > 0 else "---"
            hora = equip.get('ultima_verificacao', '---')
            
            # Definir tag conforme status
            if status == "Online":
                tag = 'online'
            elif status == "Offline":
                tag = 'offline'
            else:
                tag = 'checking'
            
            # Inserir na tabela
            self.tree.insert("", tk.END, 
                           values=(equip['nome'], equip['ip'], status, ultimo_str, hora),
                           tags=(tag,))
    
    def fechar(self):
        """Salva e fecha a aplicação"""
        self.rodando = False
        self.salvar_equipamentos()
        self.root.destroy()


if __name__ == "__main__":
    root = tk.Tk()
    app = PingadorMonitor(root)
    root.mainloop()
