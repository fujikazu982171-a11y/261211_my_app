import { Controller } from "@hotwired/stimulus"

// 登録画面の動き。規格ごとの個数から合計を出す。ここで出す合計は確認用で、保存する値はサーバーで計算する
export default class extends Controller {
  static targets = ["amount", "total"]

  connect() {
    this.update()
  }

  // 「−」「＋」ボタン。個数は 0〜999 の範囲にする（0 は空にして、登録しない規格にする）
  step({ params, currentTarget }) {
    const input = currentTarget.closest("[data-row]").querySelector("input")
    const next = Math.min(999, Math.max(0, (Number(input.value) || 0) + params.step))
    input.value = next === 0 ? "" : String(next)
    this.update()
  }

  update() {
    // unit は 1個のグラム数（端数は入力がそのままグラム数なので 1）
    const grams = this.amountTargets.reduce(
      (sum, input) => sum + (Number(input.value) || 0) * Number(input.dataset.unit),
      0
    )
    this.totalTarget.textContent = grams.toLocaleString("ja-JP")
  }
}
