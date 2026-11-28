/**
 * FastPay - Web Interactive Prototype & Architecture Engine
 * Implements 100% of the FastPay PRD (v1.0) requirements + Monthly Expense & Salary Tracker.
 */

// --- Global App State & Storage Engine ---
const FastPay = {
  profile: null,
  openingBalance: 15000.00,
  monthlySalary: 65000.00, // Monthly salary for expense tracking
  transactions: [],
  ledgerEntries: [],
  billers: [],
  notifications: [],
  settings: {
    appLock: false,
    hideBalance: false,
    pin: '1234'
  },
  currentScreen: 'screenSplash',
  navigationHistory: [],
  enteredPin: '',
  selectedTxnId: null,
  activeCameraStream: null,

  // --- Initializer & Local Storage Sync ---
  init() {
    this.loadState();
    this.updateClock();
    setInterval(() => this.updateClock(), 1000);
    this.bindEvents();

    // Splash Handshake (PRD FR-SP-2: max 2s)
    setTimeout(() => {
      if (!this.profile) {
        this.navigateTo('screenOnboarding');
      } else if (this.settings.appLock) {
        this.showPinLock();
      } else {
        this.navigateTo('screenHome');
        this.checkStartupRecovery();
      }
    }, 1200);
  },

  loadState() {
    try {
      const saved = localStorage.getItem('fastpay_state_v1');
      if (saved) {
        const parsed = JSON.parse(saved);
        this.profile = parsed.profile;
        this.openingBalance = parsed.openingBalance ?? 15000.00;
        this.monthlySalary = parsed.monthlySalary ?? 65000.00;
        this.transactions = parsed.transactions ?? [];
        this.ledgerEntries = parsed.ledgerEntries ?? [];
        this.billers = parsed.billers ?? [];
        this.notifications = parsed.notifications ?? [];
        this.settings = parsed.settings ?? this.settings;
      } else {
        this.seedDefaultData();
      }
    } catch (e) {
      console.warn('Storage init fallback:', e);
      this.seedDefaultData();
    }
  },

  saveState() {
    const data = {
      profile: this.profile,
      openingBalance: this.openingBalance,
      monthlySalary: this.monthlySalary,
      transactions: this.transactions,
      ledgerEntries: this.ledgerEntries,
      billers: this.billers,
      notifications: this.notifications,
      settings: this.settings
    };
    localStorage.setItem('fastpay_state_v1', JSON.stringify(data));
  },

  seedDefaultData() {
    this.profile = {
      id: 'usr_001',
      name: 'Sahil Pisalkar',
      mobile: '9876543210',
      upiId: 'sahil@okhdfcbank',
      bankName: 'HDFC Bank',
      createdAt: new Date().toISOString()
    };
    this.openingBalance = 15000.00;
    this.monthlySalary = 65000.00;
    this.settings = { appLock: false, hideBalance: false, pin: '1234' };

    const now = Date.now();
    this.transactions = [
      {
        id: 'FP-100',
        type: 'upi',
        category: 'rent',
        payeeName: 'Amit Sharma (Apartment Rent)',
        payeeUpiId: 'amitsharma@paytm',
        amount: 18000.00,
        note: 'October Flat Rent',
        status: 'success',
        approvalRefNo: 'APP982100',
        balanceBefore: 33000.00,
        balanceAfter: 15000.00,
        createdAt: new Date(now - 3600000 * 96).toISOString(),
        resolvedBy: 'auto'
      },
      {
        id: 'FP-104',
        type: 'loan',
        category: 'emi',
        payeeName: 'HDFC Bank Loan EMI',
        payeeUpiId: 'hdfcloan@hdfcbank',
        amount: 8500.00,
        note: 'Car Loan EMI - Oct',
        status: 'success',
        approvalRefNo: 'APP982104',
        balanceBefore: 41500.00,
        balanceAfter: 33000.00,
        createdAt: new Date(now - 3600000 * 120).toISOString(),
        resolvedBy: 'auto'
      },
      {
        id: 'FP-101',
        type: 'qr',
        category: 'food',
        payeeName: 'Blue Tokai Coffee',
        payeeUpiId: 'bluetokai@icici',
        amount: 240.00,
        note: 'Cappuccino & croissant',
        status: 'success',
        approvalRefNo: 'UPI982301',
        balanceBefore: 15000.00,
        balanceAfter: 14760.00,
        createdAt: new Date(now - 3600000 * 2).toISOString(),
        resolvedBy: 'auto'
      },
      {
        id: 'FP-102',
        type: 'recharge',
        category: 'recharge',
        payeeName: 'Airtel Prepaid',
        payeeUpiId: 'airtelpayments@airtel',
        amount: 499.00,
        note: 'Monthly 5G Plan',
        status: 'failed',
        failureReason: 'Bank server timeout. The transaction was rejected before debit. No money was deducted.',
        approvalRefNo: 'FAIL-9921',
        balanceBefore: 14760.00,
        balanceAfter: 14760.00, // Balance remains unchanged on failure
        createdAt: new Date(now - 3600000 * 18).toISOString(),
        resolvedBy: 'auto'
      },
      {
        id: 'FP-103',
        type: 'qr',
        category: 'food',
        payeeName: "Nature's Basket",
        payeeUpiId: 'naturesbasket@hdfcbank',
        amount: 850.00,
        note: 'Weekly fruits & bread',
        status: 'pending',
        approvalRefNo: 'PEND-8401',
        balanceBefore: 14760.00,
        balanceAfter: 13910.00, // On hold
        createdAt: new Date(now - 1800000).toISOString(),
        resolvedBy: 'auto'
      }
    ];

    this.ledgerEntries = [
      {
        id: 'LEDG-01',
        type: 'credit',
        amount: 15000.00,
        runningBalance: 15000.00,
        timestamp: new Date(now - 3600000 * 120).toISOString(),
        desc: 'Opening tracked bank balance'
      },
      {
        id: 'LEDG-02',
        type: 'debit',
        amount: 18000.00,
        runningBalance: 33000.00,
        timestamp: new Date(now - 3600000 * 96).toISOString(),
        desc: 'Rent payment to Amit Sharma'
      },
      {
        id: 'LEDG-03',
        type: 'debit',
        amount: 8500.00,
        runningBalance: 15000.00,
        timestamp: new Date(now - 3600000 * 120).toISOString(),
        desc: 'EMI payment to HDFC Bank'
      },
      {
        id: 'LEDG-04',
        type: 'debit',
        amount: 240.00,
        runningBalance: 14760.00,
        timestamp: new Date(now - 3600000 * 2).toISOString(),
        desc: 'Payment to Blue Tokai Coffee'
      },
      {
        id: 'LEDG-05',
        type: 'hold',
        amount: 850.00,
        runningBalance: 13910.00,
        timestamp: new Date(now - 1800000).toISOString(),
        desc: "Amount on hold for Nature's Basket"
      }
    ];

    this.billers = [
      { id: 'b1', category: 'recharge', name: 'Dad Mobile', upiId: 'jiorecharge@upi', accountNumber: '9820011223' },
      { id: 'b2', category: 'electricity', name: 'Home Power', upiId: 'msedcl@sbi', accountNumber: '028650019234' },
      { id: 'b3', category: 'loan', name: 'HDFC Personal Loan', upiId: 'hdfcloan@hdfcbank', accountNumber: 'HL-99281-2024', dueDay: 5 }
    ];

    this.notifications = [
      {
        id: 'notif_1',
        title: 'Payment Processing (₹850.00)',
        body: "Nature's Basket payment is pending bank confirmation. ₹850.00 is placed on hold.",
        transactionId: 'FP-103',
        isRead: false,
        createdAt: new Date(now - 1800000).toISOString(),
        type: 'pending_reminder'
      },
      {
        id: 'notif_2',
        title: 'Payment Failed - Money Safe',
        body: 'Airtel Prepaid of ₹499.00 failed due to bank timeout. Your money was not deducted.',
        transactionId: 'FP-102',
        isRead: true,
        createdAt: new Date(now - 3600000 * 18).toISOString(),
        type: 'payment'
      },
      {
        id: 'notif_3',
        title: 'Payment Successful',
        body: '₹240.00 paid to Blue Tokai Coffee. Updated balance: ₹14,760.00.',
        transactionId: 'FP-101',
        isRead: true,
        createdAt: new Date(now - 3600000 * 2).toISOString(),
        type: 'payment'
      }
    ];

    this.saveState();
  },

  // --- PRD Section 7.2 Balance Calculation Formula ---
  calculateAvailableBalance() {
    let debits = 0;
    let holds = 0;
    this.transactions.forEach(t => {
      if (t.status === 'success') {
        debits += t.amount;
      } else if (t.status === 'pending') {
        holds += t.amount;
      }
    });
    return this.openingBalance - debits - holds;
  },

  calculateOnHoldAmount() {
    let holds = 0;
    this.transactions.forEach(t => {
      if (t.status === 'pending') holds += t.amount;
    });
    return holds;
  },

  formatCurrency(num, hideDecimals = false) {
    return '₹' + Number(num).toLocaleString('en-IN', {
      minimumFractionDigits: hideDecimals ? 0 : 2,
      maximumFractionDigits: hideDecimals ? 0 : 2
    });
  },

  // --- Clock updater ---
  updateClock() {
    const el = document.getElementById('statusTime');
    if (!el) return;
    const now = new Date();
    let hours = now.getHours();
    let mins = now.getMinutes();
    if (mins < 10) mins = '0' + mins;
    el.textContent = `${hours}:${mins}`;
  },

  // --- Navigation Router ---
  navigateTo(screenId, back = false) {
    if (!back && this.currentScreen !== screenId) {
      this.navigationHistory.push(this.currentScreen);
    }
    document.querySelectorAll('.screen').forEach(s => s.classList.remove('active'));
    const target = document.getElementById(screenId);
    if (target) {
      target.classList.add('active');
      this.currentScreen = screenId;
    }

    // Stop active camera when leaving scanner
    if (screenId !== 'screenScanner' && this.activeCameraStream) {
      this.activeCameraStream.getTracks().forEach(track => track.stop());
      this.activeCameraStream = null;
    }

    // Bottom Navigation sync
    this.updateBottomNavState(screenId);

    // Refresh view data
    if (screenId === 'screenHome') this.renderHome();
    if (screenId === 'screenHistory') this.renderHistory();
    if (screenId === 'screenSearch') this.renderSearch();
    if (screenId === 'screenNotifications') this.renderNotifications();
    if (screenId === 'screenProfile') this.renderProfile();
    // Split Bill screen is self-contained (managed by its own IIFE module)
  },

  navigateBack() {
    if (this.navigationHistory.length > 0) {
      const prev = this.navigationHistory.pop();
      this.navigateTo(prev, true);
    } else {
      this.navigateTo('screenHome', true);
    }
  },

  updateBottomNavState(screenId) {
    document.querySelectorAll('.nav-item').forEach(btn => {
      const targetNav = btn.getAttribute('data-nav');
      if (targetNav === screenId) {
        btn.classList.add('active');
      } else {
        btn.classList.remove('active');
      }
    });

    const unread = this.notifications.filter(n => !n.isRead).length;
    const badge = document.getElementById('notifBadge');
    if (badge) {
      if (unread > 0) {
        badge.textContent = unread > 9 ? '9+' : unread;
        badge.classList.remove('hidden');
      } else {
        badge.classList.add('hidden');
      }
    }
  },

  // --- Render Home Dashboard ---
  renderHome() {
    if (!this.profile) return;
    const avail = this.calculateAvailableBalance();
    const onHold = this.calculateOnHoldAmount();

    document.getElementById('homeBankName').textContent = this.profile.bankName || 'Bank Account';
    document.getElementById('homeProfileAvatar').textContent = (this.profile.name[0] || 'U').toUpperCase();

    const balEl = document.getElementById('homeBalanceAmount');
    if (this.settings.hideBalance) {
      balEl.textContent = '₹ • • • • • •';
      document.getElementById('eyeIcon').textContent = 'visibility_off';
    } else {
      balEl.textContent = this.formatCurrency(avail);
      document.getElementById('eyeIcon').textContent = 'visibility';
    }

    const onHoldBanner = document.getElementById('onHoldBanner');
    if (onHold > 0) {
      onHoldBanner.classList.remove('hidden');
      document.getElementById('onHoldAmountText').textContent =
        this.settings.hideBalance ? '₹ • • ON HOLD (Pending)' : `${this.formatCurrency(onHold)} ON HOLD (Pending)`;
    } else {
      onHoldBanner.classList.add('hidden');
    }

    const listEl = document.getElementById('recentTxnList');
    listEl.innerHTML = '';
    const recents = this.transactions.slice(0, 4);

    if (recents.length === 0) {
      listEl.innerHTML = `<div class="text-center text-muted" style="padding:24px;">No transactions recorded yet</div>`;
      return;
    }

    recents.forEach(txn => {
      listEl.appendChild(this.createTxnCard(txn));
    });
  },

  createTxnCard(txn) {
    const card = document.createElement('div');
    card.className = 'txn-card';
    card.onclick = () => {
      if (txn.status === 'failed' || txn.status === 'refund_expected') {
        this.showResultScreen(txn);
      } else {
        this.openTransactionDetails(txn.id);
      }
    };

    const typeIconMap = {
      qr: { icon: 'qr_code_scanner', cls: 'qr' },
      recharge: { icon: 'phone_android', cls: 'recharge' },
      electricity: { icon: 'electric_bolt', cls: 'electricity' },
      loan: { icon: 'account_balance', cls: 'loan' },
      upi: { icon: 'send', cls: 'upi' }
    };
    const tMeta = typeIconMap[txn.type] || typeIconMap.qr;

    const statusBadgeMap = {
      success: { label: 'Success', icon: 'check_circle', cls: 'success' },
      failed: { label: 'Failed', icon: 'cancel', cls: 'failed' },
      pending: { label: 'Pending', icon: 'hourglass_top', cls: 'pending' },
      refund_expected: { label: 'Refund', icon: 'sync_problem', cls: 'refund' },
      cancelled: { label: 'Cancelled', icon: 'do_not_disturb_on', cls: 'cancelled' }
    };
    const sMeta = statusBadgeMap[txn.status] || statusBadgeMap.pending;

    const timeStr = new Date(txn.createdAt).toLocaleDateString('en-IN', {
      day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit'
    });

    const categoryLabel = txn.category ? ` • ${txn.category.toUpperCase()}` : '';

    card.innerHTML = `
      <div class="txn-card-left">
        <div class="txn-icon ${tMeta.cls}">
          <span class="material-symbols-rounded">${tMeta.icon}</span>
        </div>
        <div class="txn-details">
          <div class="txn-payee">${txn.payeeName}</div>
          <div class="txn-meta">${timeStr}${categoryLabel}</div>
        </div>
      </div>
      <div class="txn-card-right">
        <div class="txn-amount ${txn.status === 'cancelled' ? 'cancelled' : ''}">${this.formatCurrency(txn.amount)}</div>
        <div class="status-chip ${sMeta.cls}">
          <span class="material-symbols-rounded">${sMeta.icon}</span>
          <span>${sMeta.label}</span>
        </div>
      </div>
    `;
    return card;
  },

  // --- Startup Recovery Check (PRD Section 9.4) ---
  checkStartupRecovery() {
    const unresolved = this.transactions.find(t => t.status === 'pending');
    if (unresolved) {
      const modal = document.getElementById('recoveryModal');
      document.getElementById('recoveryPromptText').textContent =
        `We couldn't confirm your last payment of ${this.formatCurrency(unresolved.amount)} to ${unresolved.payeeName}. What happened?`;
      modal.classList.remove('hidden');

      document.getElementById('recoveryMarkFailedBtn').onclick = () => {
        this.resolvePendingTxn(unresolved.id, 'failed');
        modal.classList.add('hidden');
      };
      document.getElementById('recoveryMarkSuccessBtn').onclick = () => {
        this.resolvePendingTxn(unresolved.id, 'success');
        modal.classList.add('hidden');
      };
    }
  },

  resolvePendingTxn(txnId, newStatus) {
    const idx = this.transactions.findIndex(t => t.id === txnId);
    if (idx < 0) return;
    const t = this.transactions[idx];
    t.status = newStatus;
    t.resolvedBy = 'manual';
    t.updatedAt = new Date().toISOString();

    const currentAvail = this.calculateAvailableBalance();

    if (newStatus === 'failed') {
      this.ledgerEntries.unshift({
        id: 'LEDG-' + Date.now(),
        type: 'release',
        amount: t.amount,
        runningBalance: currentAvail,
        timestamp: new Date().toISOString(),
        desc: `Hold released for ${t.payeeName} (Marked as Failed)`
      });
      t.balanceAfter = t.balanceBefore;
    } else if (newStatus === 'success') {
      this.ledgerEntries.unshift({
        id: 'LEDG-' + Date.now(),
        type: 'debit',
        amount: t.amount,
        runningBalance: currentAvail,
        timestamp: new Date().toISOString(),
        desc: `Hold confirmed to debit for ${t.payeeName}`
      });
      t.balanceAfter = t.balanceBefore - t.amount;
    }

    this.notifications.unshift({
      id: 'notif_' + Date.now(),
      title: newStatus === 'success' ? 'Pending Payment Confirmed' : 'Pending Payment Cancelled',
      body: newStatus === 'success'
        ? `${this.formatCurrency(t.amount)} to ${t.payeeName} finalized.`
        : `Hold of ${this.formatCurrency(t.amount)} released back to balance.`,
      transactionId: t.id,
      isRead: false,
      createdAt: new Date().toISOString(),
      type: 'pending_reminder'
    });

    this.saveState();
    this.renderHome();
  },

  // --- Payment Execution Engine ---
  preparePayment({ payeeName, payeeUpiId, amount, note, type = 'qr', category = 'other' }) {
    document.getElementById('confirmPayeeName').textContent = payeeName;
    document.getElementById('confirmPayeeUpi').textContent = payeeUpiId;
    document.getElementById('confirmPayeeAvatar').textContent = (payeeName[0] || 'P').toUpperCase();
    document.getElementById('confirmAmountInput').value = amount ? amount.toFixed(2) : '';
    document.getElementById('confirmNoteInput').value = note || '';

    // Auto-select category if inferable
    const catSelect = document.getElementById('confirmCategorySelect');
    if (type === 'recharge') catSelect.value = 'recharge';
    else if (type === 'electricity') catSelect.value = 'rent';
    else if (type === 'loan') catSelect.value = 'emi';
    else catSelect.value = category || 'food';

    // First time payee warning (PRD FR-SC-6)
    const hasPaidBefore = this.transactions.some(t => t.payeeUpiId.toLowerCase() === payeeUpiId.toLowerCase());
    const firstTimeBanner = document.getElementById('firstTimePayeeWarn');
    if (!hasPaidBefore) {
      firstTimeBanner.classList.remove('hidden');
    } else {
      firstTimeBanner.classList.add('hidden');
    }

    // 2-minute duplicate payment check (PRD FR-SC-8)
    const now = Date.now();
    const dupBanner = document.getElementById('duplicatePayeeWarn');
    const isDup = this.transactions.some(t => {
      const age = now - new Date(t.createdAt).getTime();
      return age < 120000 && t.payeeUpiId.toLowerCase() === payeeUpiId.toLowerCase() && Math.abs(t.amount - amount) < 0.01;
    });
    if (isDup) {
      dupBanner.classList.remove('hidden');
    } else {
      dupBanner.classList.add('hidden');
    }

    this._paymentSession = { payeeName, payeeUpiId, type };
    this.navigateTo('screenConfirmPayment');
  },

  executePayment() {
    const amtInput = document.getElementById('confirmAmountInput');
    const amount = parseFloat(amtInput.value);
    if (!amount || amount <= 0) {
      alert('Please enter a valid payment amount.');
      return;
    }

    const note = document.getElementById('confirmNoteInput').value.trim();
    const category = document.getElementById('confirmCategorySelect').value || 'other';
    const outcome = document.getElementById('simOutcomeSelect').value;
    const session = this._paymentSession || { payeeName: 'Payee', payeeUpiId: 'payee@bank', type: 'qr' };

    // Ask UPI PIN before making payment to people (User Request)
    this.promptUpiPinForPayment({
      amount,
      note,
      category,
      outcome,
      session,
      onAuthorize: (enteredPin) => {
        this.processAuthorizedPayment({ amount, note, category, outcome, session, enteredPin });
      },
      onCancel: () => {
        console.log('Payment authorization cancelled before PIN.');
      }
    });
  },

  promptUpiPinForPayment({ amount, note, category, outcome, session, onAuthorize, onCancel }) {
    const modal = document.getElementById('upiPinModal');
    if (!modal) {
      onAuthorize('1234');
      return;
    }

    document.getElementById('upiPinPayeeName').textContent = session.payeeName;
    document.getElementById('upiPinPayeeUpi').textContent = session.payeeUpiId;
    document.getElementById('upiPinAmount').textContent = this.formatCurrency(amount);
    document.getElementById('upiPinBankLabel').textContent = `${this.profile ? this.profile.bankName : 'HDFC Bank'} • • • • 4821`;

    let pin = '';
    const updateDots = () => {
      for (let i = 0; i < 4; i++) {
        const dot = document.getElementById(`upiDot${i}`);
        if (dot) dot.classList.toggle('filled', i < pin.length);
      }
    };
    updateDots();

    modal.classList.remove('hidden');

    const handleKey = (digit) => {
      if (pin.length < 4) {
        pin += digit;
        updateDots();
      }
    };

    const handleBack = () => {
      if (pin.length > 0) {
        pin = pin.slice(0, -1);
        updateDots();
      }
    };

    const handleClear = () => {
      pin = '';
      updateDots();
    };

    const cleanup = () => {
      keyButtons.forEach(btn => btn.removeEventListener('click', onKeyClick));
      clearBtn.removeEventListener('click', handleClear);
      backBtn.removeEventListener('click', handleBack);
      confirmBtn.removeEventListener('click', submitHandler);
      cancelBtn.removeEventListener('click', closeHandler);
    };

    const closeHandler = () => {
      modal.classList.add('hidden');
      cleanup();
      if (onCancel) onCancel();
    };

    const submitHandler = () => {
      if (pin.length < 4) {
        alert('Please enter your 4-digit UPI PIN to authorize transfer.');
        return;
      }
      modal.classList.add('hidden');
      cleanup();
      if (onAuthorize) onAuthorize(pin);
    };

    const keyButtons = modal.querySelectorAll('[data-upi-key]');
    const onKeyClick = (e) => {
      const key = e.currentTarget.getAttribute('data-upi-key');
      handleKey(key);
    };
    keyButtons.forEach(btn => btn.addEventListener('click', onKeyClick));

    const clearBtn = document.getElementById('upiClearBtn');
    const backBtn = document.getElementById('upiBackBtn');
    const confirmBtn = document.getElementById('confirmUpiPinBtn');
    const cancelBtn = document.getElementById('cancelUpiPinBtn');

    clearBtn.addEventListener('click', handleClear);
    backBtn.addEventListener('click', handleBack);
    confirmBtn.addEventListener('click', submitHandler);
    cancelBtn.addEventListener('click', closeHandler);
  },

  processAuthorizedPayment({ amount, note, category, outcome, session, enteredPin }) {
    const payBtn = document.getElementById('executePayBtn');
    payBtn.disabled = true;
    payBtn.innerHTML = 'Connecting with Bank...';

    setTimeout(() => {
      payBtn.disabled = false;
      payBtn.innerHTML = 'Pay Now';

      const balanceBefore = this.calculateAvailableBalance();
      const txnId = 'FP-' + Math.floor(100000 + Math.random() * 900000);
      const refNo = 'UPI' + Math.floor(100000 + Math.random() * 900000);

      let status = 'failed';
      let failureReason = null;
      let balanceAfter = balanceBefore;

      if (outcome === 'failed_wrong_pin') {
        status = 'failed';
        failureReason = 'Payment failed: incorrect UPI PIN. No money was deducted.';
      } else if (outcome === 'success') {
        status = 'success';
        balanceAfter = balanceBefore - amount;
      } else if (outcome === 'pending') {
        status = 'pending';
        balanceAfter = balanceBefore - amount; // on hold
        failureReason = 'Bank network timed out before handshake confirmation.';
      } else if (outcome === 'failed_insufficient') {
        status = 'failed';
        failureReason = 'Payment failed: insufficient balance in your bank account. No money was deducted.';
      } else if (outcome === 'failed_bank_down') {
        status = 'failed';
        failureReason = 'Payment failed: bank servers are temporarily down. No money was deducted.';
      } else if (outcome === 'refund_expected') {
        status = 'refund_expected';
        failureReason = 'Money was debited from your bank, but payment failed at receiver bank. Refund in 3–5 working days.';
      } else if (outcome === 'cancelled') {
        status = 'cancelled';
        failureReason = 'You cancelled this payment before approving. No money was deducted.';
      }

      const newTxn = {
        id: txnId,
        type: session.type,
        category: category,
        payeeName: session.payeeName,
        payeeUpiId: session.payeeUpiId,
        amount: amount,
        note: note,
        status: status,
        failureReason: failureReason,
        approvalRefNo: refNo,
        balanceBefore: balanceBefore,
        balanceAfter: balanceAfter,
        createdAt: new Date().toISOString(),
        resolvedBy: 'auto'
      };

      this.transactions.unshift(newTxn);

      if (status === 'success') {
        this.ledgerEntries.unshift({
          id: 'LEDG-' + Date.now(),
          type: 'debit',
          amount: amount,
          runningBalance: balanceAfter,
          timestamp: new Date().toISOString(),
          desc: `Payment to ${session.payeeName} (${category.toUpperCase()})`
        });
      } else if (status === 'pending') {
        this.ledgerEntries.unshift({
          id: 'LEDG-' + Date.now(),
          type: 'hold',
          amount: amount,
          runningBalance: balanceAfter,
          timestamp: new Date().toISOString(),
          desc: `Amount placed on hold for ${session.payeeName}`
        });
      }

      this.notifications.unshift({
        id: 'notif_' + Date.now(),
        title: status === 'success' ? 'Payment Successful' : status === 'pending' ? 'Payment Processing (On Hold)' : 'Payment Failed - Money Safe',
        body: `${this.formatCurrency(amount)} to ${session.payeeName} (${category.toUpperCase()})`,
        transactionId: txnId,
        isRead: false,
        createdAt: new Date().toISOString(),
        type: 'payment'
      });

      this.saveState();
      this.showResultScreen(newTxn);
    }, 900);
  },

  // --- PRD Section 7.4 Dedicated Payment Result Screen ---
  showResultScreen(txn) {
    this.selectedTxnId = txn.id;

    const iconBox = document.getElementById('resultStatusIconBox');
    const headline = document.getElementById('resultHeadline');
    const icon = document.getElementById('resultIcon');
    const subPill = document.getElementById('resultReassuranceSub');
    const wmmCard = document.getElementById('whereIsMyMoneyCard');
    const wmmTitle = document.getElementById('wmmTitle');
    const wmmBody = document.getElementById('wmmBody');
    const wmmSubtext = document.getElementById('wmmSubtext');

    const statusCls = txn.status === 'refund_expected' ? 'refund' : txn.status;
    iconBox.className = 'result-icon-box ' + statusCls;
    headline.className = 'result-headline ' + statusCls;
    subPill.className = 'reassurance-pill-sub ' + statusCls;
    wmmCard.className = 'where-money-card mt-20 ' + statusCls;

    document.getElementById('resultAmount').textContent = this.formatCurrency(txn.amount);
    document.getElementById('resultPayeeText').textContent = `To ${txn.payeeName} (${txn.payeeUpiId})`;
    document.getElementById('resultTimeText').textContent = new Date(txn.createdAt).toLocaleDateString('en-IN', {
      day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit'
    });
    document.getElementById('resultUpdatedBal').textContent = this.formatCurrency(this.calculateAvailableBalance());
    document.getElementById('resultRefNo').textContent = txn.approvalRefNo || 'FP-FAILED';

    const deductionEl = document.getElementById('resultDeductionText');
    if (txn.status === 'success') {
      deductionEl.textContent = `-${this.formatCurrency(txn.amount)} (Debited)`;
      deductionEl.className = 'val bold text-danger';
    } else if (txn.status === 'pending') {
      deductionEl.textContent = `${this.formatCurrency(txn.amount)} (Placed On Hold)`;
      deductionEl.className = 'val bold text-warning';
    } else {
      deductionEl.textContent = '₹0.00 (Unchanged - Zero Deduction)';
      deductionEl.className = 'val bold text-success';
    }

    const failRow = document.getElementById('resultFailureReasonRow');
    if (txn.failureReason) {
      failRow.classList.remove('hidden');
      document.getElementById('resultFailureReasonText').textContent = txn.failureReason;
    } else {
      failRow.classList.add('hidden');
    }

    const noteRow = document.getElementById('resultNoteRow');
    if (txn.note) {
      noteRow.classList.remove('hidden');
      document.getElementById('resultNoteText').textContent = txn.note;
    } else {
      noteRow.classList.add('hidden');
    }

    const actionContainer = document.getElementById('resultActionContainer');
    actionContainer.innerHTML = '';

    const splitBtn = document.getElementById('resultSplitBillBtn');
    if (splitBtn) {
      if (txn.status === 'success') {
        splitBtn.classList.remove('hidden');
        splitBtn.onclick = () => this.startSplitFromTransaction(txn);
      } else {
        splitBtn.classList.add('hidden');
      }
    }

    if (txn.status === 'failed') {
      headline.textContent = 'Payment Failed';
      icon.textContent = 'cancel';
      subPill.textContent = '🛡️ YOUR MONEY WAS NOT DEDUCTED. IT IS SAFE.';
      wmmTitle.textContent = 'Your Money Is Completely Safe in Bank';
      wmmBody.textContent = 'No money was deducted from your bank account.';
      wmmSubtext.textContent = txn.failureReason || 'Payment declined by bank before any money moved.';

      const retryBtn = document.createElement('button');
      retryBtn.className = 'primary-btn mb-10';
      retryBtn.innerHTML = '<span class="material-symbols-rounded">replay</span> Retry Payment';
      retryBtn.onclick = () => {
        this.preparePayment({
          payeeName: txn.payeeName,
          payeeUpiId: txn.payeeUpiId,
          amount: txn.amount,
          note: txn.note,
          type: txn.type,
          category: txn.category
        });
      };
      actionContainer.appendChild(retryBtn);

      const syncBtn = document.createElement('button');
      syncBtn.className = 'primary-btn-outline mb-10';
      syncBtn.innerHTML = '<span class="material-symbols-rounded">account_balance_wallet</span> View Bank Balance / Statement';
      syncBtn.onclick = () => {
        document.getElementById('homeSyncBtn').click();
      };
      actionContainer.appendChild(syncBtn);
    } else if (txn.status === 'success') {
      headline.textContent = 'Payment Successful';
      icon.textContent = 'check_circle';
      subPill.textContent = 'Money debited and transferred to payee';
      wmmTitle.textContent = 'Money Transferred Successfully';
      wmmBody.textContent = `${this.formatCurrency(txn.amount)} was debited from your bank account and credited to ${txn.payeeName}.`;
      wmmSubtext.textContent = 'Your tracked balance has been updated automatically.';
    } else if (txn.status === 'pending') {
      headline.textContent = 'Payment Processing';
      icon.textContent = 'hourglass_top';
      subPill.textContent = 'Amount placed on hold pending bank confirmation';
      wmmTitle.textContent = 'Money Placed On Hold';
      wmmBody.textContent = `${this.formatCurrency(txn.amount)} is held on wait in your FastPay balance while your bank confirms the transaction.`;
      wmmSubtext.textContent = 'Please DO NOT pay again. If bank declines, hold will be released back to your balance.';

      const checkBtn = document.createElement('button');
      checkBtn.className = 'primary-btn mb-10';
      checkBtn.style.background = '#F9A825';
      checkBtn.style.color = '#212121';
      checkBtn.innerHTML = '<span class="material-symbols-rounded">sync</span> Check Status / Resolve';
      checkBtn.onclick = () => {
        this.openTransactionDetails(txn.id);
      };
      actionContainer.appendChild(checkBtn);
    } else if (txn.status === 'refund_expected') {
      headline.textContent = 'Refund in Progress';
      icon.textContent = 'sync_problem';
      subPill.textContent = 'Auto-refund within 3–5 working days';
      wmmTitle.textContent = 'Debited But Failed (Refund Coming)';
      wmmBody.textContent = 'Money was debited from your bank, but payment failed at receiver bank.';
      wmmSubtext.textContent = 'Banks usually refund within 3–5 working days (as per RBI/NPCI guidelines).';
    } else if (txn.status === 'cancelled') {
      headline.textContent = 'Payment Cancelled';
      icon.textContent = 'do_not_disturb_on';
      subPill.textContent = 'Cancelled before PIN. Zero deduction.';
      wmmTitle.textContent = 'Payment Cancelled';
      wmmBody.textContent = 'You cancelled the payment before authorizing. No money was deducted.';
      wmmSubtext.textContent = 'Your tracked balance remains untouched.';
    }

    this.navigateTo('screenResult');
  },

  // --- PRD FR-TH-4 Transaction Details Screen ---
  openTransactionDetails(txnId) {
    const txn = this.transactions.find(t => t.id === txnId);
    if (!txn) return;
    this.selectedTxnId = txnId;

    const container = document.getElementById('detailsContainer');
    const timeFull = new Date(txn.createdAt).toLocaleDateString('en-IN', {
      day: 'numeric', month: 'long', year: 'numeric', hour: '2-digit', minute: '2-digit', second: '2-digit'
    });

    container.innerHTML = `
      <div class="payee-card">
        <div class="payee-avatar">${(txn.payeeName[0] || 'P').toUpperCase()}</div>
        <div class="payee-info">
          <div class="payee-name">${txn.payeeName}</div>
          <div class="payee-upi">${txn.payeeUpiId}</div>
          <div class="amount-title mt-6" style="font-size:24px; font-weight:800;">${this.formatCurrency(txn.amount)}</div>
        </div>
      </div>

      <div class="where-money-card mt-16 ${txn.status === 'refund_expected' ? 'refund' : txn.status}">
        <div class="wmm-header">
          <div class="wmm-title-row">
            <span class="material-symbols-rounded wmm-icon">${txn.status === 'success' ? 'verified_user' : txn.status === 'pending' ? 'hourglass_top' : 'shield'}</span>
            <span class="wmm-title">${txn.status === 'success' ? 'Debited & Transferred' : txn.status === 'pending' ? 'Amount On Hold' : 'Money Not Deducted'}</span>
          </div>
          <span class="wmm-badge">Where is my money?</span>
        </div>
        <p class="wmm-body">${txn.status === 'success' ? this.formatCurrency(txn.amount) + ' successfully sent to ' + txn.payeeName : txn.status === 'pending' ? 'Held pending bank response. Do not pay again.' : 'Your money is safe in your bank account.'}</p>
        <p class="wmm-subtext">${txn.failureReason || 'Transaction processed via UPI intent handshake.'}</p>
      </div>

      <div class="section-title mt-20">Expense Category & Salary Impact</div>
      <div class="receipt-card">
        <div class="receipt-row">
          <span class="lbl">Category</span>
          <span class="val bold">${(txn.category || 'other').toUpperCase()}</span>
        </div>
        <div class="receipt-divider"></div>
        <div class="receipt-row">
          <span class="lbl">Monthly Salary</span>
          <span class="val">${this.formatCurrency(this.monthlySalary, true)}</span>
        </div>
        <div class="receipt-divider"></div>
        <div class="receipt-row">
          <span class="lbl">Category Share of Salary</span>
          <span class="val bold text-primary">${((txn.amount / this.monthlySalary) * 100).toFixed(1)}%</span>
        </div>
      </div>

      <div class="section-title mt-20">Balance Impact</div>
      <div class="receipt-card">
        <div class="receipt-row">
          <span class="lbl">Balance Before</span>
          <span class="val">${this.formatCurrency(txn.balanceBefore)}</span>
        </div>
        <div class="receipt-divider"></div>
        <div class="receipt-row">
          <span class="lbl">Outcome Effect</span>
          <span class="val bold ${txn.status === 'success' ? 'text-danger' : txn.status === 'pending' ? 'text-warning' : 'text-primary'}">
            ${txn.status === 'success' ? '-' + this.formatCurrency(txn.amount) + ' (Debited)' : txn.status === 'pending' ? this.formatCurrency(txn.amount) + ' (Held On Hold)' : '₹0.00 (No deduction)'}
          </span>
        </div>
        <div class="receipt-divider"></div>
        <div class="receipt-row">
          <span class="lbl">Balance After</span>
          <span class="val bold">${this.formatCurrency(txn.balanceAfter)}</span>
        </div>
      </div>

      <div class="section-title mt-20">Technical Details</div>
      <div class="receipt-card">
        <div class="receipt-row">
          <span class="lbl">Txn ID</span>
          <span class="val font-mono">${txn.id}</span>
        </div>
        <div class="receipt-divider"></div>
        <div class="receipt-row">
          <span class="lbl">UPI Reference ID</span>
          <span class="val font-mono">${txn.approvalRefNo || 'Pending'}</span>
        </div>
        <div class="receipt-divider"></div>
        <div class="receipt-row">
          <span class="lbl">Timestamp</span>
          <span class="val">${timeFull}</span>
        </div>
        <div class="receipt-divider"></div>
        <div class="receipt-row">
          <span class="lbl">Resolution Method</span>
          <span class="val">${txn.resolvedBy.toUpperCase()}</span>
        </div>
      </div>

      ${txn.status === 'pending' ? `
        <div class="mt-20">
          <button id="resolveSuccessBtn" class="primary-btn mb-10" style="background:#2E7D32;">Mark as Success (Debit Confirmed)</button>
          <button id="resolveFailedBtn" class="primary-btn-outline" style="color:#D32F2F; border-color:#D32F2F;">Mark as Failed (Release Hold)</button>
        </div>
      ` : ''}

      ${txn.status === 'failed' ? `
        <div class="mt-20">
          <button id="detailsRetryBtn" class="primary-btn mb-10">Retry Payment</button>
        </div>
      ` : ''}

      ${txn.status === 'success' ? `
        <div class="mt-20">
          <button id="detailsSplitBtn" class="split-expense-hero-btn w-100">
            <span class="material-symbols-rounded">group</span>
            <span>Split this Expense with Friends</span>
          </button>
        </div>
      ` : ''}
    `;

    if (txn.status === 'success') {
      const dSplitBtn = document.getElementById('detailsSplitBtn');
      if (dSplitBtn) {
        dSplitBtn.onclick = () => this.startSplitFromTransaction(txn);
      }
    }

    if (txn.status === 'pending') {
      document.getElementById('resolveSuccessBtn').onclick = () => {
        this.resolvePendingTxn(txn.id, 'success');
        this.openTransactionDetails(txn.id);
      };
      document.getElementById('resolveFailedBtn').onclick = () => {
        this.resolvePendingTxn(txn.id, 'failed');
        this.openTransactionDetails(txn.id);
      };
    }

    if (txn.status === 'failed') {
      document.getElementById('detailsRetryBtn').onclick = () => {
        this.preparePayment({
          payeeName: txn.payeeName,
          payeeUpiId: txn.payeeUpiId,
          amount: txn.amount,
          note: txn.note,
          type: txn.type,
          category: txn.category
        });
      };
    }

    this.navigateTo('screenDetails');
  },

  // Start Split Expense directly from a completed payment
  startSplitFromTransaction(txn) {
    if (!txn) return;
    if (window.FastPaySplitModule && window.FastPaySplitModule.startWithBill) {
      window.FastPaySplitModule.startWithBill({
        amount: txn.amount,
        title: `${txn.payeeName}${txn.note ? ' - ' + txn.note : ''}`
      });
    } else {
      const amtInput = document.getElementById('splitTotalAmount');
      const titleInput = document.getElementById('splitBillTitle');
      if (amtInput) amtInput.value = txn.amount;
      if (titleInput) titleInput.value = `${txn.payeeName}${txn.note ? ' - ' + txn.note : ''}`;
      this.navigateTo('screenSplitBill');
    }
  },

  // --- PRD Section 8.4 History & Expense Tracker Screen ---
  renderHistory() {
    // 1. Calculate Monthly Expense metrics
    let totalSpent = 0;
    const catSums = { emi: 0, rent: 0, food: 0, recharge: 0, shopping: 0, other: 0 };

    this.transactions.forEach(t => {
      if (t.status === 'success') {
        totalSpent += t.amount;
        const cat = t.category || 'other';
        catSums[cat] = (catSums[cat] || 0) + t.amount;
      }
    });

    const salary = this.monthlySalary || 65000;
    const remaining = Math.max(0, salary - totalSpent);

    // Update Circle Expense Tracker
    // Center: strictly just the income amount (no writing)
    const incomeEl = document.getElementById('expenseSalaryVal');
    if (incomeEl) incomeEl.textContent = this.formatCurrency(salary, true);

    const spentTextEl = document.getElementById('expenseSpentText');
    if (spentTextEl) spentTextEl.textContent = `${this.formatCurrency(totalSpent, true)} spent`;

    const remainingTextEl = document.getElementById('expenseRemainingText');
    if (remainingTextEl) remainingTextEl.textContent = `${this.formatCurrency(remaining, true)} left`;

    // Render SVG Ring Segments (in circle showing how much has been spent)
    const ringGroup = document.getElementById('ringSegmentsGroup');
    if (ringGroup) {
      ringGroup.innerHTML = '';
      const R = 82;
      const C = 2 * Math.PI * R; // ~515.22

      const catColors = {
        rent: '#F97316',
        emi: '#8B5CF6',
        food: '#10B981',
        recharge: '#06B6D4',
        shopping: '#EC4899',
        other: '#64748B'
      };

      const categoriesWithSpending = Object.keys(catSums).filter(c => catSums[c] > 0);
      let accumulatedLength = 0;

      if (salary > 0 && totalSpent > 0) {
        categoriesWithSpending.forEach(cat => {
          const amt = catSums[cat];
          const catFraction = amt / salary;
          const arcLength = catFraction * C;
          if (arcLength <= 0.5) return;

          const gap = categoriesWithSpending.length > 1 ? 4 : 0;
          const visibleLength = Math.max(1, arcLength - gap);

          const circle = document.createElementNS('http://www.w3.org/2000/svg', 'circle');
          circle.setAttribute('class', 'ring-segment');
          circle.setAttribute('cx', '110');
          circle.setAttribute('cy', '110');
          circle.setAttribute('r', R.toString());
          circle.setAttribute('stroke', catColors[cat] || '#64748B');
          circle.setAttribute('stroke-dasharray', `${visibleLength} ${C}`);
          circle.setAttribute('stroke-dashoffset', (-accumulatedLength).toString());
          circle.setAttribute('data-category', cat);
          circle.style.cursor = 'pointer';
          circle.onclick = () => {
            const currentCatFilter = document.querySelector('[data-filter-cat].active')?.getAttribute('data-filter-cat') || 'all';
            const newFilter = currentCatFilter === cat ? 'all' : cat;
            document.querySelectorAll('[data-filter-cat]').forEach(b => {
              if (b.getAttribute('data-filter-cat') === newFilter) b.classList.add('active');
              else b.classList.remove('active');
            });
            this.renderHistory();
          };

          ringGroup.appendChild(circle);
          accumulatedLength += arcLength;
        });
      }
    }

    // Render Minimal Category Dot Chips Below Circle
    const catRow = document.getElementById('circleCategoryRow');
    if (catRow) {
      catRow.innerHTML = '';
      const catNames = {
        emi: 'EMI',
        rent: 'Rent',
        food: 'Food',
        recharge: 'Recharge',
        shopping: 'Shopping',
        other: 'Other'
      };

      const activeCatFilter = document.querySelector('[data-filter-cat].active')?.getAttribute('data-filter-cat') || 'all';
      const categoriesToShow = Object.keys(catSums).filter(c => catSums[c] > 0 || c === 'emi' || c === 'rent' || c === 'food');

      categoriesToShow.forEach(cat => {
        const amt = catSums[cat] || 0;
        const chip = document.createElement('div');
        chip.className = `min-cat-chip ${activeCatFilter === cat ? 'active' : ''}`;
        chip.innerHTML = `
          <span class="min-cat-dot ${cat}"></span>
          <span>${catNames[cat]} ${this.formatCurrency(amt, true)}</span>
        `;
        chip.onclick = () => {
          const nextFilter = activeCatFilter === cat ? 'all' : cat;
          document.querySelectorAll('[data-filter-cat]').forEach(b => {
            if (b.getAttribute('data-filter-cat') === nextFilter) {
              b.classList.add('active');
            } else {
              b.classList.remove('active');
            }
          });
          this.renderHistory();
        };
        catRow.appendChild(chip);
      });
    }

    // 2. Render Transaction List with Filters
    const listEl = document.getElementById('historyGroupedList');
    listEl.innerHTML = '';

    const statusFilter = document.querySelector('[data-filter-status].active')?.getAttribute('data-filter-status') || 'all';
    const catFilter = document.querySelector('[data-filter-cat].active')?.getAttribute('data-filter-cat') || 'all';

    const filtered = this.transactions.filter(t => {
      if (statusFilter !== 'all' && t.status !== statusFilter) return false;
      if (catFilter !== 'all') {
        if (catFilter === 'emi' && t.category !== 'emi') return false;
        if (catFilter === 'rent' && t.category !== 'rent') return false;
        if (catFilter === 'food' && t.category !== 'food') return false;
        if (catFilter === 'recharge' && t.category !== 'recharge') return false;
      }
      return true;
    });

    if (filtered.length === 0) {
      listEl.innerHTML = `<div class="text-center text-muted" style="padding:40px;">No matching transactions found</div>`;
      return;
    }

    const groups = {};
    filtered.forEach(t => {
      const d = new Date(t.createdAt);
      const today = new Date();
      let key = d.toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' });
      if (d.toDateString() === today.toDateString()) key = 'Today';
      if (!groups[key]) groups[key] = [];
      groups[key].push(t);
    });

    Object.keys(groups).forEach(dateKey => {
      const heading = document.createElement('div');
      heading.className = 'date-group-heading';
      heading.textContent = dateKey;
      listEl.appendChild(heading);

      groups[dateKey].forEach(txn => {
        listEl.appendChild(this.createTxnCard(txn));
      });
    });
  },

  // --- PRD Section 8.5 Search Screen ---
  renderSearch() {
    const input = document.getElementById('searchInput');
    const q = input.value.trim().toLowerCase();
    const body = document.getElementById('searchResultsBody');
    body.innerHTML = '';

    if (!q) {
      body.innerHTML = `
        <div class="section-title mt-16">Quick Suggestions</div>
        <div class="demo-chip-grid justify-start" style="justify-content:flex-start;">
          <button class="filter-chip" onclick="FastPay.applySearch('Rent')">🏠 Rent</button>
          <button class="filter-chip" onclick="FastPay.applySearch('Loan')">🏦 Loan EMI</button>
          <button class="filter-chip" onclick="FastPay.applySearch('Coffee')">☕ Coffee (Food)</button>
          <button class="filter-chip" onclick="FastPay.applySearch('Airtel')">📱 Airtel (Failed Demo)</button>
        </div>
      `;
      return;
    }

    const matches = this.transactions.filter(t => {
      return t.payeeName.toLowerCase().includes(q) ||
        t.payeeUpiId.toLowerCase().includes(q) ||
        t.amount.toString().includes(q) ||
        (t.category && t.category.toLowerCase().includes(q)) ||
        (t.note && t.note.toLowerCase().includes(q)) ||
        (t.approvalRefNo && t.approvalRefNo.toLowerCase().includes(q));
    });

    if (matches.length === 0) {
      body.innerHTML = `<div class="text-center text-muted" style="padding:40px;">No results found for "${q}"</div>`;
      return;
    }

    body.innerHTML = `<div class="section-title mt-16">Found ${matches.length} transaction(s)</div>`;
    matches.forEach(t => body.appendChild(this.createTxnCard(t)));
  },

  applySearch(text) {
    const input = document.getElementById('searchInput');
    input.value = text;
    document.getElementById('clearSearchBtn').classList.remove('hidden');
    this.renderSearch();
  },

  // --- PRD Section 8.6 Notifications Screen ---
  renderNotifications() {
    const body = document.getElementById('notifListBody');
    body.innerHTML = '';

    if (this.notifications.length === 0) {
      body.innerHTML = `<div class="text-center text-muted" style="padding:40px;">No notifications or reminders</div>`;
      return;
    }

    this.notifications.forEach(n => {
      const item = document.createElement('div');
      item.className = 'txn-card mb-8';
      item.style.borderLeft = n.isRead ? '1px solid #EEE' : '3px solid #1565C0';

      const timeStr = new Date(n.createdAt).toLocaleDateString('en-IN', {
        day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit'
      });

      item.innerHTML = `
        <div class="txn-card-left">
          <div class="txn-icon ${n.type === 'pending_reminder' ? 'loan' : 'upi'}">
            <span class="material-symbols-rounded">${n.type === 'pending_reminder' ? 'hourglass_top' : 'notifications'}</span>
          </div>
          <div>
            <div style="font-weight:700; font-size:14px;">${n.title}</div>
            <div style="font-size:12.5px; color:#555; margin-top:2px;">${n.body}</div>
            <div style="font-size:11px; color:#999; margin-top:4px;">${timeStr}</div>
          </div>
        </div>
      `;
      item.onclick = () => {
        n.isRead = true;
        this.saveState();
        this.updateBottomNavState(this.currentScreen);
        if (n.transactionId) {
          const t = this.transactions.find(x => x.id === n.transactionId);
          if (t && (t.status === 'failed' || t.status === 'refund_expected')) {
            this.showResultScreen(t);
          } else {
            this.openTransactionDetails(n.transactionId);
          }
        } else {
          this.renderNotifications();
        }
      };
      body.appendChild(item);
    });
  },

  // --- PRD Section 8.7 Profile & QR Screen ---
  renderProfile() {
    if (!this.profile) return;
    document.getElementById('profName').textContent = this.profile.name;
    document.getElementById('profPhone').textContent = '+91 ' + this.profile.mobile;
    document.getElementById('profBankBadge').textContent = `${this.profile.bankName} • ${this.profile.upiId}`;
    document.getElementById('profAvatar').textContent = (this.profile.name[0] || 'U').toUpperCase();
    document.getElementById('receiveUpiText').textContent = this.profile.upiId;

    document.getElementById('profileSalaryDesc').textContent = `Track spending out of ${this.formatCurrency(this.monthlySalary, true)}`;
    document.getElementById('settingAppLock').checked = this.settings.appLock;
    document.getElementById('settingHideBal').checked = this.settings.hideBalance;

    const holder = document.getElementById('receiveQrCodeBox');
    holder.innerHTML = '';
    const receiveUri = this._receiveAmount
      ? `upi://pay?pa=${this.profile.upiId}&pn=${encodeURIComponent(this.profile.name)}&am=${this._receiveAmount.toFixed(2)}&cu=INR`
      : `upi://pay?pa=${this.profile.upiId}&pn=${encodeURIComponent(this.profile.name)}&cu=INR`;

    try {
      new QRCode(holder, {
        text: receiveUri,
        width: 180,
        height: 180,
        colorDark: '#1565C0',
        colorLight: '#FFFFFF',
        correctLevel: QRCode.CorrectLevel.M
      });
    } catch (e) {
      holder.innerHTML = `<div style="padding:30px; color:#666;">QR Generated for ${this.profile.upiId}</div>`;
    }
  },

  // --- Real Camera QR Scanner ---
  startLiveCamera() {
    const video = document.getElementById('cameraVideo');
    const placeholder = document.getElementById('cameraPlaceholder');
    const canvas = document.getElementById('cameraCanvas');
    const ctx = canvas.getContext('2d');

    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      alert('Camera API not accessible in this environment. Use the Instant Demo QRs below to test!');
      return;
    }

    navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } })
      .then(stream => {
        this.activeCameraStream = stream;
        video.srcObject = stream;
        video.style.display = 'block';
        placeholder.style.display = 'none';
        video.play();

        const tick = () => {
          if (video.readyState === video.HAVE_ENOUGH_DATA && this.activeCameraStream) {
            canvas.height = video.videoHeight;
            canvas.width = video.videoWidth;
            ctx.drawImage(video, 0, 0, canvas.width, canvas.height);
            const imgData = ctx.getImageData(0, 0, canvas.width, canvas.height);
            if (window.jsQR) {
              const code = jsQR(imgData.data, imgData.width, imgData.height, { inversionAttempts: 'dontInvert' });
              if (code && code.data) {
                this.parseAndProceedQr(code.data);
                return;
              }
            }
          }
          if (this.activeCameraStream) requestAnimationFrame(tick);
        };
        requestAnimationFrame(tick);
      })
      .catch(err => {
        alert('Camera permission denied or camera not found. Please pick any of the sample merchant QRs below to test!');
      });
  },

  parseAndProceedQr(uriString) {
    if (this.activeCameraStream) {
      this.activeCameraStream.getTracks().forEach(t => t.stop());
      this.activeCameraStream = null;
    }

    try {
      const url = new URL(uriString.trim());
      if (!url.protocol.startsWith('upi')) throw new Error('Not a UPI link');
      const pa = url.searchParams.get('pa');
      const pn = url.searchParams.get('pn') || (pa ? pa.split('@')[0] : 'Merchant');
      const am = parseFloat(url.searchParams.get('am') || '0');
      const tn = url.searchParams.get('tn') || '';

      if (!pa) throw new Error('Missing payee address (pa)');

      this.preparePayment({
        payeeName: decodeURIComponent(pn),
        payeeUpiId: pa,
        amount: am > 0 ? am : null,
        note: decodeURIComponent(tn),
        type: 'qr',
        category: 'food'
      });
    } catch (e) {
      alert("This isn't a valid UPI QR code. Valid format: upi://pay?pa=merchant@bank&pn=Merchant");
    }
  },

  // --- PIN Lock System ---
  showPinLock() {
    this.enteredPin = '';
    this.updatePinDots();
    document.getElementById('pinLockModal').classList.remove('hidden');
  },

  handleKeypad(digit) {
    if (this.enteredPin.length < 4) {
      this.enteredPin += digit;
      this.updatePinDots();
      if (this.enteredPin.length === 4) {
        setTimeout(() => {
          if (this.enteredPin === this.settings.pin) {
            document.getElementById('pinLockModal').classList.add('hidden');
            this.navigateTo('screenHome');
            this.checkStartupRecovery();
          } else {
            alert('Incorrect PIN. Default is 1234.');
            this.enteredPin = '';
            this.updatePinDots();
          }
        }, 150);
      }
    }
  },

  updatePinDots() {
    const dots = document.querySelectorAll('.pin-dot');
    dots.forEach((dot, idx) => {
      if (idx < this.enteredPin.length) {
        dot.classList.add('filled');
      } else {
        dot.classList.remove('filled');
      }
    });
  },

  promptEditSalary() {
    const str = prompt('Enter your monthly salary / income (₹):', this.monthlySalary || 65000);
    if (str !== null) {
      const val = parseFloat(str);
      if (!isNaN(val) && val > 0) {
        this.monthlySalary = val;
        this.saveState();
        this.renderHistory();
        if (this.currentScreen === 'screenProfile') this.renderProfile();
      }
    }
  },

  // --- UI Event Listeners Binder ---
  bindEvents() {
    document.getElementById('viewToggleBtn').onclick = () => {
      document.getElementById('phoneFrame').classList.toggle('full-screen');
    };
    document.getElementById('quickSeedBtn').onclick = () => {
      if (confirm('Reset prototype data to default sample state?')) {
        this.seedDefaultData();
        location.reload();
      }
    };

    // PROMINENT FAILED SCREEN DEMO BUTTON ON HOME SCREEN
    document.getElementById('quickFailedDemoBtn').onclick = () => {
      let failedTxn = this.transactions.find(t => t.status === 'failed');
      if (!failedTxn) {
        failedTxn = {
          id: 'FP-FAIL-DEMO',
          type: 'recharge',
          category: 'recharge',
          payeeName: 'Airtel Prepaid',
          payeeUpiId: 'airtelpayments@airtel',
          amount: 499.00,
          note: 'Monthly 5G Data Pack',
          status: 'failed',
          failureReason: 'Bank server timeout. The bank declined the transaction before funds moved. No money was deducted.',
          approvalRefNo: 'FAIL-9941',
          balanceBefore: this.calculateAvailableBalance(),
          balanceAfter: this.calculateAvailableBalance(),
          createdAt: new Date().toISOString(),
          resolvedBy: 'auto'
        };
      }
      this.showResultScreen(failedTxn);
    };

    // Edit Monthly Salary buttons
    document.getElementById('editSalaryBtn').onclick = () => this.promptEditSalary();
    document.getElementById('profileChangeSalaryBtn').onclick = () => this.promptEditSalary();

    // Onboarding Form
    document.getElementById('obSubmitBtn').onclick = () => {
      const name = document.getElementById('obName').value.trim();
      const mobile = document.getElementById('obMobile').value.trim();
      const bank = document.getElementById('obBank').value;
      const upi = document.getElementById('obUpi').value.trim();
      const salary = parseFloat(document.getElementById('obSalary').value) || 65000;
      const opening = parseFloat(document.getElementById('obOpeningBalance').value) || 15000;

      if (!name || mobile.length !== 10 || !upi.includes('@')) {
        alert('Please fill valid details (Name, 10-digit phone, and UPI ID with @).');
        return;
      }

      this.profile = {
        id: 'usr_' + Date.now(),
        name, mobile, upiId: upi, bankName: bank, createdAt: new Date().toISOString()
      };
      this.monthlySalary = salary;
      this.openingBalance = opening;
      this.saveState();
      this.navigateTo('screenHome');
    };

    // Bottom Navigation Bar (Search on the LEFT of Home button)
    document.querySelectorAll('.nav-item').forEach(btn => {
      btn.onclick = () => {
        const screenId = btn.getAttribute('data-nav');
        if (screenId) this.navigateTo(screenId);
      };
    });
    document.getElementById('navScanFab').onclick = () => this.navigateTo('screenScanner');

    // Balance Card controls
    document.getElementById('balanceEyeBtn').onclick = () => {
      this.settings.hideBalance = !this.settings.hideBalance;
      this.saveState();
      this.renderHome();
    };

    document.getElementById('homeSyncBtn').onclick = () => {
      document.getElementById('syncBalanceInput').value = this.calculateAvailableBalance().toFixed(2);
      this.renderLedgerAuditList();
      document.getElementById('syncModal').classList.remove('hidden');
    };

    document.getElementById('closeSyncModalBtn').onclick = () => {
      document.getElementById('syncModal').classList.add('hidden');
    };

    // Modal Tabs
    document.querySelectorAll('.modal-tab').forEach(t => {
      t.onclick = () => {
        document.querySelectorAll('.modal-tab').forEach(b => b.classList.remove('active'));
        document.querySelectorAll('.tab-pane').forEach(p => p.classList.remove('active'));
        t.classList.add('active');
        document.getElementById(t.getAttribute('data-tab')).classList.add('active');
      };
    });

    document.getElementById('submitSyncBtn').onclick = () => {
      const val = parseFloat(document.getElementById('syncBalanceInput').value);
      if (!isNaN(val) && val >= 0) {
        const diff = val - this.calculateAvailableBalance();
        this.openingBalance += diff;
        this.ledgerEntries.unshift({
          id: 'LEDG-' + Date.now(),
          type: 'adjust',
          amount: Math.abs(diff),
          runningBalance: val,
          timestamp: new Date().toISOString(),
          desc: diff >= 0 ? `Manual sync adjustment (+${this.formatCurrency(diff)})` : `Manual sync adjustment (-${this.formatCurrency(Math.abs(diff))})`
        });
        this.saveState();
        document.getElementById('syncModal').classList.add('hidden');
        this.renderHome();
      }
    };

    // Quick Actions
    document.getElementById('qaRecharge').onclick = () => this.navigateTo('screenRecharge');
    document.getElementById('qaElectricity').onclick = () => this.navigateTo('screenElectricity');
    document.getElementById('qaLoan').onclick = () => this.navigateTo('screenLoan');
    document.getElementById('qaSendUpi').onclick = () => {
      const upi = prompt('Enter recipient UPI ID (e.g. name@okhdfcbank):');
      if (upi && upi.includes('@')) {
        this.preparePayment({
          payeeName: upi.split('@')[0].toUpperCase(),
          payeeUpiId: upi,
          type: 'upi',
          category: 'other'
        });
      }
    };

    document.getElementById('seeAllHistoryBtn').onclick = () => this.navigateTo('screenHistory');
    document.getElementById('homeProfileAvatar').onclick = () => this.navigateTo('screenProfile');

    // Scanner controls
    document.getElementById('scannerBackBtn').onclick = () => this.navigateBack();
    document.getElementById('startCamBtn').onclick = () => this.startLiveCamera();
    document.querySelectorAll('.demo-qr-chip').forEach(chip => {
      chip.onclick = () => {
        const qr = chip.getAttribute('data-qr');
        this.parseAndProceedQr(qr);
      };
    });
    document.getElementById('manualQrBtn').onclick = () => {
      const code = prompt('Paste UPI QR Link (upi://pay?...) or UPI ID:');
      if (code) {
        if (code.startsWith('upi://')) {
          this.parseAndProceedQr(code);
        } else if (code.includes('@')) {
          this.preparePayment({
            payeeName: code.split('@')[0].toUpperCase(),
            payeeUpiId: code,
            type: 'upi',
            category: 'food'
          });
        }
      }
    };

    // Confirm Payment controls
    document.getElementById('confirmBackBtn').onclick = () => this.navigateBack();
    document.getElementById('executePayBtn').onclick = () => this.executePayment();

    // Result Screen controls
    document.getElementById('resultCloseBtn').onclick = () => this.navigateTo('screenHome');
    document.getElementById('resultDoneBtn').onclick = () => this.navigateTo('screenHome');
    document.getElementById('resultShareBtn').onclick = () => alert('Receipt details copied to clipboard!');
    document.getElementById('copyRefBtn').onclick = () => alert('Reference ID copied to clipboard!');
    document.getElementById('resultReportBtn').onclick = () => alert('FastPay Support ticket raised. Ref ID attached.');

    // History Filters & Expense Pill filter shortcuts
    document.querySelectorAll('[data-filter-status]').forEach(btn => {
      btn.onclick = () => {
        document.querySelectorAll('[data-filter-status]').forEach(b => b.classList.remove('active'));
        btn.classList.add('active');
        this.renderHistory();
      };
    });
    document.querySelectorAll('[data-filter-cat]').forEach(btn => {
      btn.onclick = () => {
        document.querySelectorAll('[data-filter-cat]').forEach(b => b.classList.remove('active'));
        btn.classList.add('active');
        this.renderHistory();
      };
    });
    document.querySelectorAll('.expense-pill-item').forEach(pill => {
      pill.onclick = () => {
        const cat = pill.getAttribute('data-cat-filter');
        document.querySelectorAll('[data-filter-cat]').forEach(b => {
          if (b.getAttribute('data-filter-cat') === cat) {
            b.classList.add('active');
          } else {
            b.classList.remove('active');
          }
        });
        this.renderHistory();
      };
    });

    document.getElementById('exportCsvBtn').onclick = () => {
      const csv = 'Date,Category,Type,Payee,UPI ID,Amount,Status,RefNo\n' +
        this.transactions.map(t => `"${t.createdAt}","${t.category || 'other'}","${t.type}","${t.payeeName}","${t.payeeUpiId}",${t.amount},"${t.status}","${t.approvalRefNo}"`).join('\n');
      const blob = new Blob([csv], { type: 'text/csv' });
      const a = document.createElement('a');
      a.href = URL.createObjectURL(blob);
      a.download = 'FastPay_Transactions_ExpenseReport.csv';
      a.click();
    };

    // Details Back
    document.getElementById('detailsBackBtn').onclick = () => this.navigateBack();

    // Search controls
    document.getElementById('searchInput').oninput = () => {
      const clearBtn = document.getElementById('clearSearchBtn');
      if (document.getElementById('searchInput').value) {
        clearBtn.classList.remove('hidden');
      } else {
        clearBtn.classList.add('hidden');
      }
      this.renderSearch();
    };
    document.getElementById('clearSearchBtn').onclick = () => {
      document.getElementById('searchInput').value = '';
      document.getElementById('clearSearchBtn').classList.add('hidden');
      this.renderSearch();
    };

    // Notifications controls
    document.getElementById('markAllReadBtn').onclick = () => {
      this.notifications.forEach(n => n.isRead = true);
      this.saveState();
      this.renderNotifications();
      this.updateBottomNavState(this.currentScreen);
    };

    // Profile controls
    document.getElementById('profileBackBtn').onclick = () => this.navigateBack();
    document.getElementById('setReceiveAmtBtn').onclick = () => {
      const amtStr = prompt('Enter request amount (₹):', this._receiveAmount || '');
      if (amtStr !== null) {
        const amt = parseFloat(amtStr);
        this._receiveAmount = !isNaN(amt) && amt > 0 ? amt : null;
        const tag = document.getElementById('receiveAmtTag');
        if (this._receiveAmount) {
          tag.textContent = `Requesting ${this.formatCurrency(this._receiveAmount)}`;
          tag.classList.remove('hidden');
        } else {
          tag.classList.add('hidden');
        }
        this.renderProfile();
      }
    };
    document.getElementById('shareQrBtn').onclick = () => alert('Receive QR code copied to clipboard!');

    document.getElementById('settingAppLock').onchange = (e) => {
      this.settings.appLock = e.target.checked;
      this.saveState();
    };
    document.getElementById('settingHideBal').onchange = (e) => {
      this.settings.hideBalance = e.target.checked;
      this.saveState();
      this.renderHome();
    };
    document.getElementById('aboutBtn').onclick = () => {
      alert('FastPay v1.0 (Draft)\nOffline-First Android UPI Client\nTheme: White, Blue, Green\nIncludes Monthly Salary & Expense Tracker.\nZero custom server, total data privacy.');
    };
    document.getElementById('resetDataBtn').onclick = () => {
      if (confirm('Permanently reset all local data, ledger, and profile?')) {
        localStorage.removeItem('fastpay_state_v1');
        location.reload();
      }
    };

    // Recharge Screen
    document.getElementById('rechargeBackBtn').onclick = () => this.navigateBack();
    document.querySelectorAll('.plan-card').forEach(p => {
      p.onclick = () => {
        document.querySelectorAll('.plan-card').forEach(c => c.classList.remove('active'));
        p.classList.add('active');
      };
    });
    document.getElementById('rcProceedBtn').onclick = () => {
      const mobile = document.getElementById('rcMobile').value.trim();
      const op = document.getElementById('rcOperator').value;
      const activePlan = document.querySelector('.plan-card.active');
      const amt = parseFloat(activePlan.getAttribute('data-amount')) || 299;
      if (mobile.length !== 10) {
        alert('Please enter a 10-digit mobile number.');
        return;
      }
      this.preparePayment({
        payeeName: `${op} Recharge`,
        payeeUpiId: `${op.toLowerCase().replace(/[^a-z]/g, '')}@upi`,
        amount: amt,
        note: `Mobile recharge for +91 ${mobile}`,
        type: 'recharge',
        category: 'recharge'
      });
    };

    // Electricity Screen
    document.getElementById('electricityBackBtn').onclick = () => this.navigateBack();
    document.getElementById('ebProceedBtn').onclick = () => {
      const prov = document.getElementById('ebProvider').value;
      const cNo = document.getElementById('ebConsumerNo').value.trim();
      const amt = parseFloat(document.getElementById('ebAmount').value);
      if (!cNo || !amt || amt <= 0) {
        alert('Please enter consumer number and valid bill amount.');
        return;
      }
      this.preparePayment({
        payeeName: prov,
        payeeUpiId: `${prov.split(' ')[0].toLowerCase()}@sbi`,
        amount: amt,
        note: `Electricity Bill Cons: ${cNo}`,
        type: 'electricity',
        category: 'rent'
      });
    };

    // Loan Screen
    document.getElementById('loanBackBtn').onclick = () => this.navigateBack();
    document.getElementById('lnProceedBtn').onclick = () => {
      const lender = document.getElementById('lnLender').value;
      const acct = document.getElementById('lnAccountNo').value.trim();
      const amt = parseFloat(document.getElementById('lnAmount').value);
      if (!acct || !amt || amt <= 0) {
        alert('Please enter loan account and EMI amount.');
        return;
      }
      this.preparePayment({
        payeeName: lender,
        payeeUpiId: `${lender.split(' ')[0].toLowerCase()}loan@upi`,
        amount: amt,
        note: `EMI for Loan Acct ${acct}`,
        type: 'loan',
        category: 'emi'
      });
    };

    // Keypad controls for PIN Lock
    document.querySelectorAll('.key-btn[data-key]').forEach(btn => {
      btn.onclick = () => this.handleKeypad(btn.getAttribute('data-key'));
    });
    document.getElementById('keypadClear').onclick = () => {
      this.enteredPin = '';
      this.updatePinDots();
    };
    document.getElementById('keypadBack').onclick = () => {
      this.enteredPin = this.enteredPin.slice(0, -1);
      this.updatePinDots();
    };
  },

  renderLedgerAuditList() {
    const list = document.getElementById('ledgerAuditList');
    list.innerHTML = '';
    this.ledgerEntries.forEach(entry => {
      const row = document.createElement('div');
      row.className = 'ledger-row';
      const timeStr = new Date(entry.timestamp).toLocaleDateString('en-IN', {
        day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit'
      });
      row.innerHTML = `
        <div>
          <span class="ledger-tag ${entry.type}">${entry.type.toUpperCase()}</span>
          <div style="font-weight:600;">${entry.desc || 'Ledger event'}</div>
          <div class="text-muted" style="font-size:10.5px;">${timeStr}</div>
        </div>
        <div style="text-align:right;">
          <div style="font-weight:700;">${entry.type === 'debit' || entry.type === 'hold' ? '-' : '+'}${this.formatCurrency(entry.amount)}</div>
          <div class="text-muted" style="font-size:10.5px;">Run: ${this.formatCurrency(entry.runningBalance)}</div>
        </div>
      `;
      list.appendChild(row);
    });
  }
};

// Initialize app when DOM is ready
window.addEventListener('DOMContentLoaded', () => {
  FastPay.init();
});

/* ============================================================
   SPLIT BILL MODULE (Enhanced)
   - Split from Contacts, Saved Groups, or manual Phone Number/UPI ID
   - Post-payment one-tap splitting from Result & Details screen
   - Equal, Custom, and Percentage split options
============================================================ */
(function () {
  const DEFAULT_CONTACTS = [
    { id: 'c1', name: 'Rahul Sharma', phone: '9820123456', upiId: 'rahul@okhdfcbank' },
    { id: 'c2', name: 'Priya Patel', phone: '9876543211', upiId: 'priya@paytm' },
    { id: 'c3', name: 'Sneha Verma', phone: '9811223344', upiId: 'sneha@icici' },
    { id: 'c4', name: 'Amit Kumar', phone: '9899001122', upiId: 'amit@upi' },
    { id: 'c5', name: 'Vikram Singh', phone: '9822334455', upiId: 'vikram@axisbank' },
    { id: 'c6', name: 'Ananya Roy', phone: '9833445566', upiId: 'ananya@oksbi' },
    { id: 'c7', name: 'Rohan Mehta', phone: '9844556677', upiId: 'rohan@ybl' },
    { id: 'c8', name: 'Tanvi Joshi', phone: '9855667788', upiId: 'tanvi@paytm' }
  ];

  let GROUPS = [
    { id: 'g1', name: '👥 Flatmates', memberIds: ['c1', 'c2', 'c3'] },
    { id: 'g2', name: '🏖️ Goa Trip', memberIds: ['c1', 'c4', 'c5', 'c6'] },
    { id: 'g3', name: '🍕 Lunch Squad', memberIds: ['c2', 'c4', 'c7'] }
  ];

  const S = {
    friends: [],       // [{ id, name, phone, upiId, override }]
    method: 'equal',   // 'equal' | 'custom' | 'percent'
    totalAmount: 0,
    title: '',
    shares: [],        // [{ name, upiId, amount, percent, sent }]
    selectedContactIds: new Set()
  };

  function fmt(n) {
    return '₹' + Number(n).toLocaleString('en-IN', { minimumFractionDigits: 0, maximumFractionDigits: 2 });
  }

  function avatarLetter(name) {
    return (name || '?')[0].toUpperCase();
  }

  function showStep(n) {
    document.getElementById('splitStep1').style.display = n === 1 ? 'block' : 'none';
    document.getElementById('splitStep2').style.display = n === 2 ? 'block' : 'none';
    document.getElementById('splitStep3').style.display = n === 3 ? 'block' : 'none';
  }

  function renderGroups() {
    const scroll = document.getElementById('splitGroupsScroll');
    if (!scroll) return;
    scroll.innerHTML = '';

    GROUPS.forEach(g => {
      const chip = document.createElement('div');
      chip.className = 'group-chip';
      chip.innerHTML = `<span>${g.name}</span><span style="font-size:10px; color:#64748B;">(${g.memberIds.length})</span>`;
      chip.onclick = () => {
        g.memberIds.forEach(mId => {
          const contact = DEFAULT_CONTACTS.find(c => c.id === mId);
          if (contact && !S.friends.some(f => f.upiId === contact.upiId)) {
            S.friends.push({
              id: Date.now() + Math.random(),
              name: contact.name,
              phone: contact.phone,
              upiId: contact.upiId,
              override: 0
            });
          }
        });
        document.querySelectorAll('.group-chip').forEach(c => c.classList.remove('active'));
        chip.classList.add('active');
        renderFriendsList();
      };
      scroll.appendChild(chip);
    });
  }

  function renderFriendsList() {
    const list = document.getElementById('splitFriendsList');
    if (!list) return;
    list.innerHTML = '';

    const saveAsGroupBtn = document.getElementById('saveAsGroupBtn');
    if (saveAsGroupBtn) {
      if (S.friends.length >= 2) {
        saveAsGroupBtn.classList.remove('hidden');
      } else {
        saveAsGroupBtn.classList.add('hidden');
      }
    }

    if (S.friends.length === 0) {
      list.innerHTML = `
        <div class="text-muted text-center" style="padding:14px; background:#F8FAFC; border-radius:12px; font-size:12px;">
          No friends added yet. Pick a group above, choose from Contacts, or add by phone/UPI below.
        </div>
      `;
      return;
    }

    S.friends.forEach((f, i) => {
      const row = document.createElement('div');
      row.className = 'split-friend-row';

      let overrideHtml = '';
      if (S.method === 'custom') {
        overrideHtml = `<input type="number" class="split-friend-override" data-idx="${i}"
          placeholder="₹" value="${f.override || ''}" title="Custom amount" min="0" />`;
      } else if (S.method === 'percent') {
        overrideHtml = `<input type="number" class="split-friend-override" data-idx="${i}"
          placeholder="%" value="${f.override || ''}" title="Percentage" min="0" max="100" />`;
      }

      row.innerHTML = `
        <div class="split-friend-avatar">${avatarLetter(f.name)}</div>
        <div class="split-friend-info">
          <div class="split-friend-name">${f.name}</div>
          <div class="split-friend-upi">${f.phone ? '+91 ' + f.phone + ' • ' : ''}${f.upiId}</div>
        </div>
        ${overrideHtml}
        <button class="split-remove-btn" data-idx="${i}" title="Remove">
          <span class="material-symbols-rounded">close</span>
        </button>
      `;
      list.appendChild(row);
    });

    list.querySelectorAll('.split-friend-override').forEach(input => {
      input.addEventListener('input', e => {
        const idx = parseInt(e.target.dataset.idx);
        S.friends[idx].override = parseFloat(e.target.value) || 0;
      });
    });

    list.querySelectorAll('.split-remove-btn').forEach(btn => {
      btn.addEventListener('click', e => {
        const idx = parseInt(btn.dataset.idx);
        S.friends.splice(idx, 1);
        renderFriendsList();
      });
    });
  }

  function openContactsPicker() {
    const modal = document.getElementById('contactsModal');
    if (!modal) return;

    S.selectedContactIds.clear();
    const container = document.getElementById('contactsListContainer');
    const searchInput = document.getElementById('contactSearchInput');
    const countEl = document.getElementById('selectedContactsCount');
    if (searchInput) searchInput.value = '';

    const renderList = (filter = '') => {
      container.innerHTML = '';
      const filtered = DEFAULT_CONTACTS.filter(c =>
        c.name.toLowerCase().includes(filter.toLowerCase()) ||
        c.phone.includes(filter) ||
        c.upiId.toLowerCase().includes(filter.toLowerCase())
      );

      if (filtered.length === 0) {
        container.innerHTML = `<div class="text-muted text-center" style="padding:20px;">No contacts matching "${filter}"</div>`;
        return;
      }

      filtered.forEach(c => {
        const row = document.createElement('div');
        const isSelected = S.selectedContactIds.has(c.id);
        row.className = `contact-item-row ${isSelected ? 'selected' : ''}`;
        row.innerHTML = `
          <div class="contact-avatar">${avatarLetter(c.name)}</div>
          <div class="contact-meta">
            <div class="contact-name">${c.name}</div>
            <div class="contact-phone-upi">+91 ${c.phone} • ${c.upiId}</div>
          </div>
          <span class="material-symbols-rounded contact-check-icon">${isSelected ? 'check_circle' : 'radio_button_unchecked'}</span>
        `;
        row.onclick = () => {
          if (S.selectedContactIds.has(c.id)) {
            S.selectedContactIds.delete(c.id);
          } else {
            S.selectedContactIds.add(c.id);
          }
          if (countEl) countEl.textContent = `${S.selectedContactIds.size} selected`;
          renderList(searchInput ? searchInput.value : '');
        };
        container.appendChild(row);
      });
    };

    if (countEl) countEl.textContent = '0 selected';
    renderList();

    if (searchInput) {
      searchInput.oninput = () => renderList(searchInput.value.trim());
    }

    modal.classList.remove('hidden');

    document.getElementById('closeContactsModalBtn').onclick = () => {
      modal.classList.add('hidden');
    };

    document.getElementById('addSelectedContactsBtn').onclick = () => {
      S.selectedContactIds.forEach(id => {
        const contact = DEFAULT_CONTACTS.find(c => c.id === id);
        if (contact && !S.friends.some(f => f.upiId === contact.upiId)) {
          S.friends.push({
            id: Date.now() + Math.random(),
            name: contact.name,
            phone: contact.phone,
            upiId: contact.upiId,
            override: 0
          });
        }
      });
      modal.classList.add('hidden');
      renderFriendsList();
    };
  }

  function addFriendManual() {
    const nameInput = document.getElementById('friendNameInput');
    const inputEl = document.getElementById('friendUpiInput');
    let raw = inputEl.value.trim();
    let name = nameInput.value.trim();

    if (!raw) {
      inputEl.focus();
      return;
    }

    let phone = null;
    let upiId = raw;

    const digitsOnly = raw.replace(/\D/g, '');
    if (digitsOnly.length === 10 && !raw.includes('@')) {
      phone = digitsOnly;
      upiId = `${digitsOnly}@upi`;
      if (!name) name = `Friend (${digitsOnly.slice(-4)})`;
    } else if (raw.includes('@')) {
      upiId = raw;
      if (!name) name = raw.split('@')[0];
    } else {
      upiId = `${raw}@upi`;
      if (!name) name = raw;
    }

    S.friends.push({
      id: Date.now(),
      name: name,
      phone: phone,
      upiId: upiId,
      override: 0
    });

    nameInput.value = '';
    inputEl.value = '';
    nameInput.focus();
    renderFriendsList();
  }

  function openCreateGroupModal() {
    const modal = document.getElementById('createGroupModal');
    if (!modal) return;

    const nameInput = document.getElementById('groupNameInput');
    nameInput.value = '';
    const pickList = document.getElementById('groupContactsPickList');
    pickList.innerHTML = '';

    const selectedIds = new Set();
    S.friends.forEach(f => {
      const match = DEFAULT_CONTACTS.find(c => c.upiId === f.upiId);
      if (match) selectedIds.add(match.id);
    });

    DEFAULT_CONTACTS.forEach(c => {
      const item = document.createElement('div');
      item.className = 'group-pick-item';
      const isChecked = selectedIds.has(c.id);
      item.innerHTML = `
        <input type="checkbox" id="gpick_${c.id}" ${isChecked ? 'checked' : ''} />
        <label for="gpick_${c.id}" style="cursor:pointer; flex:1;">
          <strong>${c.name}</strong> <span style="font-size:11px; color:#64748B;">(+91 ${c.phone})</span>
        </label>
      `;
      const checkbox = item.querySelector('input');
      checkbox.onchange = () => {
        if (checkbox.checked) selectedIds.add(c.id);
        else selectedIds.delete(c.id);
      };
      pickList.appendChild(item);
    });

    modal.classList.remove('hidden');

    document.getElementById('closeCreateGroupBtn').onclick = () => modal.classList.add('hidden');
    document.getElementById('cancelCreateGroupBtn').onclick = () => modal.classList.add('hidden');

    document.getElementById('saveGroupSubmitBtn').onclick = () => {
      const groupName = nameInput.value.trim();
      if (!groupName) {
        nameInput.focus();
        return;
      }
      if (selectedIds.size === 0) {
        alert('Please select at least 1 contact for this group.');
        return;
      }

      const newGroup = {
        id: 'g_' + Date.now(),
        name: groupName,
        memberIds: Array.from(selectedIds)
      };
      GROUPS.push(newGroup);
      modal.classList.add('hidden');
      renderGroups();
      alert(`Group "${groupName}" created successfully!`);
    };
  }

  function computeShares() {
    const n = S.friends.length + 1; // friends + you
    const total = S.totalAmount;
    let shares = [];

    if (S.method === 'equal') {
      const each = total / n;
      S.friends.forEach(f => {
        shares.push({ name: f.name, upiId: f.upiId, amount: each, percent: 100 / n, sent: false });
      });
    } else if (S.method === 'custom') {
      S.friends.forEach(f => {
        const amt = f.override || 0;
        shares.push({ name: f.name, upiId: f.upiId, amount: amt, percent: total > 0 ? (amt / total) * 100 : 0, sent: false });
      });
    } else if (S.method === 'percent') {
      S.friends.forEach(f => {
        const pct = f.override || 0;
        const amt = (pct / 100) * total;
        shares.push({ name: f.name, upiId: f.upiId, amount: amt, percent: pct, sent: false });
      });
    }
    return shares;
  }

  function renderStep2() {
    S.shares = computeShares();

    const summary = document.getElementById('splitSummaryCard');
    const n = S.friends.length + 1;
    const methodLabel = { equal: 'Equal Split', custom: 'Custom Split', percent: 'Percentage Split' }[S.method];
    summary.innerHTML = `
      <div class="split-summary-title">${S.title || 'Bill Split'}</div>
      <div class="split-summary-amount">${fmt(S.totalAmount)}</div>
      <div class="split-summary-meta">${n} people · Each ≈ ${fmt(S.totalAmount / n)}</div>
      <div class="split-summary-method-badge">
        <span class="material-symbols-rounded" style="font-size:13px;">splitscreen</span>
        ${methodLabel}
      </div>
    `;

    const sharesList = document.getElementById('splitSharesList');
    sharesList.innerHTML = '';
    S.shares.forEach((share, i) => {
      const row = document.createElement('div');
      row.className = 'split-share-row';
      row.id = `shareRow_${i}`;
      row.innerHTML = `
        <div class="split-share-avatar">${avatarLetter(share.name)}</div>
        <div class="split-share-info">
          <div class="split-share-name">${share.name}</div>
          <div class="split-share-upi">${share.upiId}</div>
        </div>
        <div class="split-share-amount">
          <div class="split-share-amt-val">${fmt(share.amount)}</div>
          <div class="split-share-pct">${share.percent.toFixed(1)}%</div>
        </div>
        <button class="split-request-btn" data-idx="${i}">
          <span class="material-symbols-rounded">send</span>Request
        </button>
      `;
      sharesList.appendChild(row);
    });

    sharesList.querySelectorAll('.split-request-btn').forEach(btn => {
      btn.addEventListener('click', e => {
        const idx = parseInt(btn.dataset.idx);
        sendRequest(idx);
      });
    });

    showStep(2);
  }

  function sendRequest(idx) {
    const share = S.shares[idx];
    if (!share || share.sent) return;
    share.sent = true;
    const row = document.getElementById(`shareRow_${idx}`);
    if (row) row.classList.add('requested');
    const btn = row ? row.querySelector('.split-request-btn') : null;
    if (btn) {
      btn.classList.add('sent');
      btn.innerHTML = `<span class="material-symbols-rounded">check</span>Sent`;
    }
  }

  function renderStep3() {
    const doneList = document.getElementById('splitDoneList');
    const doneSubtext = document.getElementById('splitDoneSubtext');
    const sentCount = S.shares.filter(s => s.sent).length;
    const totalRequested = S.shares.filter(s => s.sent).reduce((a, s) => a + s.amount, 0);

    doneSubtext.textContent = `${sentCount} request${sentCount !== 1 ? 's' : ''} · ${fmt(totalRequested)} to collect`;

    doneList.innerHTML = '';
    S.shares.filter(s => s.sent).forEach(share => {
      const row = document.createElement('div');
      row.className = 'split-done-row';
      row.innerHTML = `
        <div class="split-done-avatar">${avatarLetter(share.name)}</div>
        <div>
          <div class="split-done-name">${share.name}</div>
          <div class="split-done-upi">${share.upiId}</div>
        </div>
        <div class="split-done-amt">${fmt(share.amount)}</div>
      `;
      doneList.appendChild(row);
    });
    showStep(3);
  }

  function resetSplit() {
    S.friends = [];
    S.method = 'equal';
    S.totalAmount = 0;
    S.title = '';
    S.shares = [];

    const amtInput = document.getElementById('splitTotalAmount');
    const titleInput = document.getElementById('splitBillTitle');
    const nameInput = document.getElementById('friendNameInput');
    const upiInput = document.getElementById('friendUpiInput');
    if (amtInput) amtInput.value = '';
    if (titleInput) titleInput.value = '';
    if (nameInput) nameInput.value = '';
    if (upiInput) upiInput.value = '';

    document.querySelectorAll('.split-method-tab').forEach(t => {
      t.classList.toggle('active', t.dataset.method === 'equal');
    });

    document.querySelectorAll('.group-chip').forEach(c => c.classList.remove('active'));

    renderFriendsList();
    showStep(1);
  }

  function startWithBill({ amount, title }) {
    resetSplit();
    S.totalAmount = amount;
    S.title = title || '';

    const amtInput = document.getElementById('splitTotalAmount');
    const titleInput = document.getElementById('splitBillTitle');
    if (amtInput) amtInput.value = amount;
    if (titleInput) titleInput.value = title || '';

    renderGroups();
    renderFriendsList();
    showStep(1);
    FastPay.navigateTo('screenSplitBill');
  }

  function initSplitBill() {
    renderGroups();

    // Method tabs
    document.querySelectorAll('.split-method-tab').forEach(tab => {
      tab.addEventListener('click', () => {
        S.method = tab.dataset.method;
        document.querySelectorAll('.split-method-tab').forEach(t => t.classList.remove('active'));
        tab.classList.add('active');
        renderFriendsList();
      });
    });

    // Pick from Contacts button
    document.getElementById('openContactsPickerBtn')?.addEventListener('click', () => {
      openContactsPicker();
    });

    // Add manual friend button (phone or UPI)
    document.getElementById('addFriendBtn')?.addEventListener('click', () => {
      addFriendManual();
    });

    document.getElementById('friendUpiInput')?.addEventListener('keydown', e => {
      if (e.key === 'Enter') addFriendManual();
    });

    // Save as Group button
    document.getElementById('saveAsGroupBtn')?.addEventListener('click', () => {
      openCreateGroupModal();
    });

    // Open New Group modal button
    document.getElementById('openNewGroupBtn')?.addEventListener('click', () => {
      openCreateGroupModal();
    });

    // Calculate split button
    const calcBtn = document.getElementById('splitCalculateBtn');
    if (calcBtn) {
      calcBtn.addEventListener('click', () => {
        const amtVal = parseFloat(document.getElementById('splitTotalAmount')?.value);
        if (!amtVal || amtVal <= 0) {
          document.getElementById('splitTotalAmount')?.focus();
          return;
        }
        if (S.friends.length === 0) {
          alert('Please add at least 1 friend (from contacts, group, or phone/UPI ID) to split the bill.');
          return;
        }
        S.totalAmount = amtVal;
        S.title = document.getElementById('splitBillTitle')?.value.trim() || '';
        renderStep2();
      });
    }

    document.getElementById('splitBackToStep1Btn')?.addEventListener('click', () => showStep(1));

    document.getElementById('splitRequestAllBtn')?.addEventListener('click', () => {
      S.shares.forEach((_, i) => sendRequest(i));
      setTimeout(() => renderStep3(), 400);
    });

    document.getElementById('splitNewSplitBtn')?.addEventListener('click', () => resetSplit());

    document.getElementById('splitBillBackBtn')?.addEventListener('click', () => {
      FastPay.navigateTo('screenHome');
    });

    document.getElementById('splitBillResetBtn')?.addEventListener('click', () => resetSplit());

    renderFriendsList();
  }

  // Export module for global use
  window.FastPaySplitModule = {
    startWithBill,
    resetSplit,
    getFriends: () => S.friends
  };

  document.addEventListener('DOMContentLoaded', () => {
    initSplitBill();

    document.getElementById('qaSplitBill')?.addEventListener('click', () => {
      renderGroups();
      renderFriendsList();
      FastPay.navigateTo('screenSplitBill');
    });
  });
})();
