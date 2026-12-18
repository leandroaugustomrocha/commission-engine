import { createElement } from "lwc";
import PayoutBatchActions from "c/payoutBatchActions";
import getSummary from "@salesforce/apex/PayoutBatchController.getSummary";
import runAction from "@salesforce/apex/PayoutBatchController.runAction";
import { refreshApex } from "@salesforce/apex";
import { notifyRecordUpdateAvailable } from "lightning/uiRecordApi";

jest.mock(
  "@salesforce/apex/PayoutBatchController.getSummary",
  () => {
    const { createApexTestWireAdapter } = require("@salesforce/sfdx-lwc-jest");
    return { default: createApexTestWireAdapter(jest.fn()) };
  },
  { virtual: true }
);
jest.mock(
  "@salesforce/apex/PayoutBatchController.runAction",
  () => ({ default: jest.fn() }),
  { virtual: true }
);
jest.mock(
  "@salesforce/apex",
  () => ({ refreshApex: jest.fn(() => Promise.resolve()) }),
  { virtual: true }
);
jest.mock("@salesforce/i18n/currency", () => ({ default: "BRL" }), {
  virtual: true
});

const RECORD_ID = "a01000000000001AAA";

// Waits for pending promises (Apex mock + re-render); the rule targets component code, not tests
// eslint-disable-next-line @lwc/lwc/no-async-operation
const flushPromises = () => new Promise((resolve) => setTimeout(resolve, 0));

const byId = (element, id) =>
  element.shadowRoot.querySelector(`[data-id="${id}"]`);

function summary(nextAction, status = "Draft") {
  return { status, totalAmount: 150.5, commissionCount: 3, nextAction };
}

async function render(data) {
  const element = createElement("c-payout-batch-actions", {
    is: PayoutBatchActions
  });
  element.recordId = RECORD_ID;
  document.body.appendChild(element);
  getSummary.emit(data);
  await flushPromises();
  return element;
}

function listenToasts(element) {
  const handler = jest.fn();
  element.addEventListener("lightning__showtoast", handler);
  return handler;
}

describe("c-payout-batch-actions", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("shows status, count and total from the wire", async () => {
    const element = await render(summary("approve", "Pending Approval"));

    expect(byId(element, "status").textContent).toBe("Pending Approval");
    expect(byId(element, "count").textContent).toBe("3");
    const total = byId(element, "total");
    expect(total.value).toBe(150.5);
    expect(total.currencyCode).toBe("BRL");
  });

  it.each([
    ["prepare", "Preparar lote"],
    ["approve", "Aprovar"],
    ["markPaid", "Marcar como pago"],
    ["export", "Enviar ao ERP"]
  ])("labels the %s button as %s", async (action, label) => {
    const element = await render(summary(action));

    expect(byId(element, "action").label).toBe(label);
    expect(byId(element, "no-action")).toBeNull();
  });

  it("shows no button when there is no next action", async () => {
    const element = await render(summary(null, "Paid"));

    expect(byId(element, "action")).toBeNull();
    expect(byId(element, "no-action").textContent.trim()).toBe(
      "Nenhuma ação disponível"
    );
  });

  it("runs the action, refreshes and shows a success toast", async () => {
    runAction.mockResolvedValue();
    const element = await render(summary("prepare"));
    const toasts = listenToasts(element);

    byId(element, "action").click();
    await flushPromises();

    expect(runAction).toHaveBeenCalledWith({
      batchId: RECORD_ID,
      action: "prepare"
    });
    expect(refreshApex).toHaveBeenCalledTimes(1);
    expect(notifyRecordUpdateAvailable).toHaveBeenCalledWith([
      { recordId: RECORD_ID }
    ]);
    expect(toasts).toHaveBeenCalledTimes(1);
    expect(toasts.mock.calls[0][0].detail.variant).toBe("success");
    expect(byId(element, "spinner")).toBeNull();
  });

  it("says the ERP export was queued, not finished", async () => {
    runAction.mockResolvedValue();
    const element = await render(summary("export", "Paid"));
    const toasts = listenToasts(element);

    byId(element, "action").click();
    await flushPromises();

    expect(runAction).toHaveBeenCalledWith({
      batchId: RECORD_ID,
      action: "export"
    });
    const detail = toasts.mock.calls[0][0].detail;
    expect(detail.variant).toBe("success");
    expect(detail.message).toContain("Envio ao ERP iniciado");
  });

  it("shows the spinner while the action runs", async () => {
    let finish;
    runAction.mockReturnValue(
      new Promise((resolve) => {
        finish = resolve;
      })
    );
    const element = await render(summary("approve"));

    byId(element, "action").click();
    await Promise.resolve();
    expect(byId(element, "spinner")).not.toBeNull();

    finish();
    await flushPromises();
    expect(byId(element, "spinner")).toBeNull();
  });

  it("shows an error toast with the server message", async () => {
    runAction.mockRejectedValue({
      body: { message: "O lote PAY-0001 está com status Draft." }
    });
    const element = await render(summary("approve"));
    const toasts = listenToasts(element);

    byId(element, "action").click();
    await flushPromises();

    const detail = toasts.mock.calls[0][0].detail;
    expect(detail.variant).toBe("error");
    expect(detail.message).toBe("O lote PAY-0001 está com status Draft.");
    expect(refreshApex).not.toHaveBeenCalled();
  });

  it("shows the wire error message", async () => {
    const element = createElement("c-payout-batch-actions", {
      is: PayoutBatchActions
    });
    element.recordId = RECORD_ID;
    document.body.appendChild(element);
    getSummary.error({ message: "Lote de pagamento não encontrado." });
    await flushPromises();

    expect(byId(element, "error").textContent).toBe(
      "Lote de pagamento não encontrado."
    );
  });
});
