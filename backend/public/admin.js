(() => {
  let accessToken = null;
  let activeTab = 'reviews';

  const loginCard = document.getElementById('loginCard');
  const dashboard = document.getElementById('dashboard');
  const loginForm = document.getElementById('loginForm');
  const loginError = document.getElementById('loginError');
  const adminIdentity = document.getElementById('adminIdentity');
  const panel = document.getElementById('panel');

  async function api(path, options = {}) {
    const res = await fetch('/api/v1' + path, {
      ...options,
      headers: {
        'Content-Type': 'application/json',
        ...(accessToken ? { Authorization: 'Bearer ' + accessToken } : {}),
        ...(options.headers || {}),
      },
    });
    const body = await res.json();
    if (!res.ok || !body.success) {
      throw new Error(body?.error?.message || 'Request failed');
    }
    return body.data;
  }

  function clearNode(el) {
    while (el.firstChild) el.removeChild(el.firstChild);
  }

  function makeTable(headers, rows) {
    const table = document.createElement('table');
    const thead = document.createElement('thead');
    const tr = document.createElement('tr');
    for (const h of headers) {
      const th = document.createElement('th');
      th.textContent = h;
      tr.appendChild(th);
    }
    thead.appendChild(tr);
    table.appendChild(thead);

    const tbody = document.createElement('tbody');
    for (const row of rows) {
      const rowEl = document.createElement('tr');
      for (const cell of row) {
        const td = document.createElement('td');
        if (cell instanceof Node) td.appendChild(cell);
        else td.textContent = String(cell ?? '');
        rowEl.appendChild(td);
      }
      tbody.appendChild(rowEl);
    }
    table.appendChild(tbody);
    return table;
  }

  async function renderTab() {
    clearNode(panel);
    const loading = document.createElement('p');
    loading.textContent = 'Loading...';
    panel.appendChild(loading);

    try {
      if (activeTab === 'reviews') {
        const data = await api('/admin/reviews');
        clearNode(panel);

        const h3a = document.createElement('h3');
        h3a.textContent = 'Open Risk / Manual Review Cases (' + data.riskCases.length + ')';
        panel.appendChild(h3a);

        const riskRows = data.riskCases.map((rc) => {
          const actions = document.createElement('div');
          actions.className = 'row';
          const approveBtn = document.createElement('button');
          approveBtn.textContent = 'Approve';
          approveBtn.onclick = async () => {
            await api('/admin/reviews/' + rc.id + '/resolve', {
              method: 'POST',
              body: JSON.stringify({ decision: 'APPROVE_SETTLEMENT', notes: 'Approved in Ops console' }),
            });
            renderTab();
          };
          const rejectBtn = document.createElement('button');
          rejectBtn.className = 'danger';
          rejectBtn.textContent = 'Reject & Refund';
          rejectBtn.onclick = async () => {
            await api('/admin/reviews/' + rc.id + '/resolve', {
              method: 'POST',
              body: JSON.stringify({ decision: 'REJECT_AND_REFUND', notes: 'Rejected in Ops console' }),
            });
            renderTab();
          };
          actions.appendChild(approveBtn);
          actions.appendChild(rejectBtn);
          return [
            rc.transfer ? rc.transfer.reference : '-',
            rc.user.email,
            rc.reason,
            rc.status,
            actions,
          ];
        });
        panel.appendChild(makeTable(['Transfer', 'Customer', 'Reason', 'Status', 'Actions'], riskRows));

        const h3b = document.createElement('h3');
        h3b.style.marginTop = '24px';
        h3b.textContent = 'KYC Review Queue (' + data.kycReviewQueue.length + ')';
        panel.appendChild(h3b);

        const kycRows = data.kycReviewQueue.map((k) => {
          const actions = document.createElement('div');
          actions.className = 'row';
          const approveBtn = document.createElement('button');
          approveBtn.textContent = 'Approve KYC';
          approveBtn.onclick = async () => {
            await api('/admin/kyc/' + k.id + '/decision', {
              method: 'POST',
              body: JSON.stringify({ decision: 'APPROVED' }),
            });
            renderTab();
          };
          actions.appendChild(approveBtn);
          return [k.user.email, k.documentType, k.status, k.submittedAt, actions];
        });
        panel.appendChild(makeTable(['Customer', 'Document', 'Status', 'Submitted', 'Actions'], kycRows));
      } else if (activeTab === 'transfers') {
        const list = await api('/admin/transfers?limit=50');
        clearNode(panel);
        const rows = list.map((t) => [
          t.reference,
          t.customer.email,
          t.beneficiary.fullName + ' (' + t.beneficiary.bankName + ')',
          (t.sendAmountMinor / 100).toFixed(2) + ' ' + t.sourceCurrency,
          (t.expectedPayoutMinor / 100).toFixed(2) + ' ' + t.destinationCurrency,
          t.status,
        ]);
        panel.appendChild(makeTable(['Ref', 'Customer', 'Recipient', 'Send', 'Payout', 'Status'], rows));
      } else if (activeTab === 'users') {
        const users = await api('/admin/users?limit=50');
        clearNode(panel);
        const rows = users.map((u) => [
          u.email,
          u.firstName + ' ' + u.lastName,
          u.role,
          u.accountStatus,
          u.kycStatus,
        ]);
        panel.appendChild(makeTable(['Email', 'Name', 'Role', 'Account', 'KYC'], rows));
      } else if (activeTab === 'support') {
        const cases = await api('/admin/support?limit=50');
        clearNode(panel);
        const rows = cases.map((c) => {
          const resolveBtn = document.createElement('button');
          resolveBtn.textContent = 'Mark Resolved';
          resolveBtn.onclick = async () => {
            await api('/admin/support/' + c.id, {
              method: 'PATCH',
              body: JSON.stringify({ status: 'RESOLVED' }),
            });
            renderTab();
          };
          return [c.user.email, c.subject, c.status, c.createdAt, resolveBtn];
        });
        panel.appendChild(makeTable(['Customer', 'Subject', 'Status', 'Created', 'Action'], rows));
      } else if (activeTab === 'audit') {
        const events = await api('/admin/audit-events?limit=50');
        clearNode(panel);
        const rows = events.map((e) => [
          e.createdAt,
          e.action,
          e.actorRole || '-',
          e.targetType,
          e.targetId || '-',
        ]);
        panel.appendChild(makeTable(['Timestamp', 'Action', 'Role', 'Target', 'Target ID'], rows));
      }
    } catch (err) {
      clearNode(panel);
      const p = document.createElement('p');
      p.className = 'error';
      p.textContent = err.message;
      panel.appendChild(p);
    }
  }

  loginForm.addEventListener('submit', async (e) => {
    e.preventDefault();
    loginError.textContent = '';
    try {
      const email = document.getElementById('emailInput').value;
      const password = document.getElementById('passwordInput').value;
      const data = await api('/auth/login', {
        method: 'POST',
        body: JSON.stringify({ email, password }),
      });
      if (data.user.role !== 'ADMIN' && data.user.role !== 'COMPLIANCE') {
        throw new Error('Administrator or Compliance role is required.');
      }
      accessToken = data.accessToken;
      adminIdentity.textContent = data.user.email + ' (' + data.user.role + ')';
      loginCard.classList.add('hidden');
      dashboard.classList.remove('hidden');
      renderTab();
    } catch (err) {
      loginError.textContent = err.message;
    }
  });

  document.getElementById('logoutBtn').addEventListener('click', () => {
    accessToken = null;
    dashboard.classList.add('hidden');
    loginCard.classList.remove('hidden');
  });

  document.getElementById('refreshBtn').addEventListener('click', renderTab);

  for (const btn of document.querySelectorAll('.tab')) {
    btn.addEventListener('click', () => {
      for (const b of document.querySelectorAll('.tab')) b.classList.remove('active');
      btn.classList.add('active');
      activeTab = btn.dataset.tab;
      renderTab();
    });
  }
})();
