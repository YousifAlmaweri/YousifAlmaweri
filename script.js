const form = document.getElementById('application-form');
const listEl = document.getElementById('application-list');
const summaryEl = document.getElementById('summary');
const statusFilter = document.getElementById('status-filter');
const sortOrder = document.getElementById('sort-order');
const companySelect = document.getElementById('company-select');
const newCompanyInput = document.getElementById('new-company');
const addCompanyBtn = document.getElementById('add-company');

const STORAGE_KEY = 'applications';
const COMPANY_KEY = 'companies';

const defaultCompanies = [
  'Google',
  'Microsoft',
  'Amazon',
  'Meta',
  'Apple',
  'Netflix',
  'Adobe',
  'Salesforce',
  'ServiceNow',
  'IBM',
];

function loadApplications() {
  const data = localStorage.getItem(STORAGE_KEY);
  if (data) return JSON.parse(data);

  const starter = [
    {
      id: crypto.randomUUID(),
      company: defaultCompanies[0],
      role: 'Software Engineering Intern',
      location: 'Remote',
      source: 'Company site',
      status: 'Applied',
      stage: 'Waiting on recruiter reply',
      appliedDate: new Date().toISOString().slice(0, 10),
      notes: 'Submitted tailored resume and cover letter.',
      link: 'https://careers.google.com',
      createdAt: Date.now(),
    },
  ];
  localStorage.setItem(STORAGE_KEY, JSON.stringify(starter));
  return starter;
}

let applications = loadApplications();

function loadCompanies() {
  const data = localStorage.getItem(COMPANY_KEY);
  if (data) return JSON.parse(data);
  localStorage.setItem(COMPANY_KEY, JSON.stringify(defaultCompanies));
  return [...defaultCompanies];
}

let companies = loadCompanies();

function syncCompaniesFromApplications() {
  const set = new Set(companies.map((name) => name.toLowerCase()));
  applications.forEach((app) => {
    if (!set.has(app.company.toLowerCase())) {
      companies.push(app.company);
      set.add(app.company.toLowerCase());
    }
  });
  saveCompanies();
}

syncCompaniesFromApplications();

function saveCompanies() {
  localStorage.setItem(COMPANY_KEY, JSON.stringify(companies));
}

function renderCompanyOptions(selected) {
  const options = companies
    .sort((a, b) => a.localeCompare(b))
    .map((company) => `<option value="${company}" ${company === selected ? 'selected' : ''}>${company}</option>`) 
    .join('');
  companySelect.innerHTML = `<option value="" disabled ${selected ? '' : 'selected'}>Select a company</option>${options}`;
}

function saveApplications() {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(applications));
}

function formatDate(dateString) {
  if (!dateString) return 'Not set';
  const date = new Date(dateString);
  return date.toLocaleDateString(undefined, { month: 'short', day: 'numeric', year: 'numeric' });
}

function renderSummary(filtered) {
  const total = filtered.length;
  const statuses = ['Applied', 'Phone Screen', 'Interview', 'Offer', 'Rejected'];
  const counts = Object.fromEntries(statuses.map((s) => [s, 0]));

  filtered.forEach((app) => {
    counts[app.status] = (counts[app.status] || 0) + 1;
  });

  summaryEl.innerHTML = `
    <div class="summary__card">
      <p class="summary__label">Total</p>
      <p class="summary__value">${total}</p>
    </div>
    ${statuses
      .map(
        (status) => `
          <div class="summary__card">
            <p class="summary__label">${status}</p>
            <p class="summary__value">${counts[status]}</p>
          </div>
        `,
      )
      .join('')}
  `;
}

function renderList() {
  let filtered = [...applications];

  if (statusFilter.value !== 'all') {
    filtered = filtered.filter((app) => app.status === statusFilter.value);
  }

  switch (sortOrder.value) {
    case 'oldest':
      filtered.sort((a, b) => a.createdAt - b.createdAt);
      break;
    case 'company':
      filtered.sort((a, b) => a.company.localeCompare(b.company));
      break;
    default:
      filtered.sort((a, b) => b.createdAt - a.createdAt);
  }

  renderSummary(filtered);

  if (!filtered.length) {
    listEl.innerHTML = '<div class="empty">No applications yet. Add your first entry to start tracking.</div>';
    return;
  }

  const statusOptions = ['Applied', 'Phone Screen', 'Interview', 'Offer', 'Rejected'];

  listEl.innerHTML = filtered
    .map((app) => {
      const link = app.link ? `<a href="${app.link}" target="_blank" rel="noopener">View role</a>` : '';
      return `
        <article class="card">
          <div class="card__row">
            <div>
              <h3 class="card__title">${app.company}</h3>
              <p class="card__meta">${app.role}${app.location ? ` • ${app.location}` : ''}</p>
            </div>
            <span class="badge ${app.status}">${app.status}</span>
          </div>
          <div class="card__body">
            <p>Applied: ${formatDate(app.appliedDate)}</p>
            <p>Source: ${app.source || 'Not set'}</p>
            <p>Stage: ${app.stage || 'Not set'}</p>
            ${app.notes ? `<p>Notes: ${app.notes}</p>` : ''}
            ${link}
          </div>
          <div class="card__actions">
            <label>
              Status
              <select data-id="${app.id}" class="status-select">
                ${statusOptions
                  .map((status) => `<option value="${status}" ${status === app.status ? 'selected' : ''}>${status}</option>`)
                  .join('')}
              </select>
            </label>
            <label>
              Stage
              <input type="text" value="${app.stage || ''}" data-id="${app.id}" class="stage-input" placeholder="Next step" />
            </label>
            <button data-id="${app.id}" class="save-stage">Save update</button>
            <button data-id="${app.id}" class="danger delete">Delete</button>
          </div>
        </article>
      `;
    })
    .join('');
}

function addApplication(data) {
  applications.push({ ...data, id: crypto.randomUUID(), createdAt: Date.now() });
  saveApplications();
  renderList();
}

function addCompany(name) {
  const trimmed = name.trim();
  if (!trimmed) return;
  const exists = companies.some((company) => company.toLowerCase() === trimmed.toLowerCase());
  if (exists) {
    companySelect.value = companies.find((company) => company.toLowerCase() === trimmed.toLowerCase());
    return;
  }
  companies.push(trimmed);
  saveCompanies();
  renderCompanyOptions(trimmed);
  companySelect.value = trimmed;
  newCompanyInput.value = '';
}

form.addEventListener('submit', (event) => {
  event.preventDefault();
  const formData = new FormData(form);
  const data = Object.fromEntries(formData.entries());
  addApplication(data);
  form.reset();
  renderCompanyOptions();
});

addCompanyBtn.addEventListener('click', () => addCompany(newCompanyInput.value));

renderCompanyOptions();

statusFilter.addEventListener('change', renderList);
sortOrder.addEventListener('change', renderList);

listEl.addEventListener('change', (event) => {
  if (event.target.classList.contains('status-select')) {
    const id = event.target.dataset.id;
    const app = applications.find((item) => item.id === id);
    if (app) {
      app.status = event.target.value;
      saveApplications();
      renderList();
    }
  }
});

listEl.addEventListener('click', (event) => {
  if (event.target.classList.contains('delete')) {
    const id = event.target.dataset.id;
    applications = applications.filter((app) => app.id !== id);
    saveApplications();
    renderList();
  }

  if (event.target.classList.contains('save-stage')) {
    const id = event.target.dataset.id;
    const stageInput = listEl.querySelector(`.stage-input[data-id="${id}"]`);
    const app = applications.find((item) => item.id === id);
    if (app && stageInput) {
      app.stage = stageInput.value;
      saveApplications();
      renderList();
    }
  }
});

renderList();
