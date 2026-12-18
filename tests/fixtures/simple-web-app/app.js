(function () {
  const SESSION_KEY = 'blupaw_demo_user';
  const TASKS_KEY = 'blupaw_demo_tasks';
  const VALID_EMAIL = 'demo@blupaw.dev';
  const VALID_PASSWORD = 'blupaw-123';

  function getPage() {
    return document.body.getAttribute('data-page');
  }

  function showError(element, message) {
    element.textContent = message;
    element.hidden = false;
  }

  function clearError(element) {
    element.textContent = '';
    element.hidden = true;
  }

  function initLoginPage() {
    const form = document.getElementById('login-form');
    const emailInput = document.getElementById('email');
    const passwordInput = document.getElementById('password');
    const errorBox = document.getElementById('login-error');

    if (sessionStorage.getItem(SESSION_KEY)) {
      window.location.href = '/tasks.html';
      return;
    }

    form.addEventListener('submit', function (event) {
      event.preventDefault();
      clearError(errorBox);

      const email = emailInput.value.trim();
      const password = passwordInput.value;

      if (!email || !password) {
        showError(errorBox, 'Email and password are required.');
        return;
      }

      if (email !== VALID_EMAIL || password !== VALID_PASSWORD) {
        showError(errorBox, 'Invalid email or password.');
        return;
      }

      sessionStorage.setItem(SESSION_KEY, email);
      window.location.href = '/tasks.html';
    });
  }

  function loadTasks() {
    try {
      const raw = localStorage.getItem(TASKS_KEY);
      return raw ? JSON.parse(raw) : [];
    } catch {
      return [];
    }
  }

  function saveTasks(tasks) {
    localStorage.setItem(TASKS_KEY, JSON.stringify(tasks));
  }

  function initTasksPage() {
    const user = sessionStorage.getItem(SESSION_KEY);
    if (!user) {
      window.location.href = '/index.html';
      return;
    }

    const userBadge = document.querySelector('[data-testid="current-user"]');
    const logoutBtn = document.getElementById('logout-btn');
    const taskForm = document.getElementById('task-form');
    const taskInput = document.getElementById('task-title');
    const taskError = document.getElementById('task-error');
    const emptyState = document.getElementById('empty-state');
    const taskList = document.getElementById('task-list');

    userBadge.textContent = user;

    logoutBtn.addEventListener('click', function () {
      sessionStorage.removeItem(SESSION_KEY);
      window.location.href = '/index.html';
    });

    function renderTasks() {
      const tasks = loadTasks();
      taskList.innerHTML = '';
      emptyState.hidden = tasks.length > 0;

      tasks.forEach(function (task) {
        const li = document.createElement('li');
        li.className = 'task-item' + (task.done ? ' is-done' : '');

        const label = document.createElement('label');
        label.className = 'task-label';

        const checkbox = document.createElement('input');
        checkbox.type = 'checkbox';
        checkbox.checked = Boolean(task.done);
        checkbox.setAttribute('aria-label', 'Mark ' + task.title + ' as done');
        checkbox.addEventListener('change', function () {
          const updated = loadTasks().map(function (item) {
            return item.id === task.id ? { ...item, done: checkbox.checked } : item;
          });
          saveTasks(updated);
          renderTasks();
        });

        const textSpan = document.createElement('span');
        textSpan.textContent = task.title;

        label.appendChild(checkbox);
        label.appendChild(textSpan);

        const deleteBtn = document.createElement('button');
        deleteBtn.type = 'button';
        deleteBtn.className = 'btn-danger';
        deleteBtn.setAttribute('data-testid', 'delete-task');
        deleteBtn.textContent = 'Delete';
        deleteBtn.addEventListener('click', function () {
          const remaining = loadTasks().filter(function (item) {
            return item.id !== task.id;
          });
          saveTasks(remaining);
          renderTasks();
        });

        li.appendChild(label);
        li.appendChild(deleteBtn);
        taskList.appendChild(li);
      });
    }

    taskForm.addEventListener('submit', function (event) {
      event.preventDefault();
      clearError(taskError);

      const title = taskInput.value.trim();
      if (!title) {
        showError(taskError, 'Task title cannot be empty.');
        return;
      }

      const tasks = loadTasks();
      tasks.push({ id: String(Date.now()), title: title, done: false });
      saveTasks(tasks);
      taskInput.value = '';
      renderTasks();
    });

    renderTasks();
  }

  document.addEventListener('DOMContentLoaded', function () {
    const page = getPage();
    if (page === 'login') {
      initLoginPage();
    } else if (page === 'tasks') {
      initTasksPage();
    }
  });
})();
