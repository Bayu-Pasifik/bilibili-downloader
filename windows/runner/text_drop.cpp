#include "text_drop.h"

#include <oleidl.h>

#include <utility>

#include "utils.h"

namespace {

FORMATETC TextFormat() {
  return {CF_UNICODETEXT, nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL};
}

class TextDrop : public IDropTarget {
 public:
  explicit TextDrop(std::function<void(const std::string&)> on_text)
      : on_text_(std::move(on_text)) {}

  HRESULT __stdcall QueryInterface(REFIID id, void** object) override {
    if (id == IID_IUnknown || id == IID_IDropTarget) {
      *object = static_cast<IDropTarget*>(this);
      AddRef();
      return S_OK;
    }
    *object = nullptr;
    return E_NOINTERFACE;
  }
  ULONG __stdcall AddRef() override { return ++references_; }
  ULONG __stdcall Release() override {
    const ULONG left = --references_;
    if (left == 0) delete this;
    return left;
  }

  HRESULT __stdcall DragEnter(IDataObject* data, DWORD, POINTL,
                              DWORD* effect) override {
    FORMATETC format = TextFormat();
    has_text_ = data->QueryGetData(&format) == S_OK;
    Choose(effect);
    return S_OK;
  }
  HRESULT __stdcall DragOver(DWORD, POINTL, DWORD* effect) override {
    Choose(effect);
    return S_OK;
  }
  HRESULT __stdcall DragLeave() override { return S_OK; }

  HRESULT __stdcall Drop(IDataObject* data, DWORD, POINTL,
                         DWORD* effect) override {
    Choose(effect);
    FORMATETC format = TextFormat();
    STGMEDIUM medium = {};
    if (FAILED(data->GetData(&format, &medium))) return S_OK;
    if (const auto* text =
            static_cast<const wchar_t*>(::GlobalLock(medium.hGlobal))) {
      // Sumber tidak dijamin mengakhiri teks dengan nol.
      const std::wstring copy(
          text, ::wcsnlen(text, ::GlobalSize(medium.hGlobal) / sizeof(wchar_t)));
      ::GlobalUnlock(medium.hGlobal);
      on_text_(Utf8FromUtf16(copy.c_str()));
    }
    ::ReleaseStgMedium(&medium);
    return S_OK;
  }

 private:
  // Browser menawarkan link sebagai salin atau tautan.
  void Choose(DWORD* effect) const {
    if (!has_text_) {
      *effect = DROPEFFECT_NONE;
    } else if (*effect & DROPEFFECT_COPY) {
      *effect = DROPEFFECT_COPY;
    } else {
      *effect &= DROPEFFECT_LINK;
    }
  }

  std::function<void(const std::string&)> on_text_;
  ULONG references_ = 1;
  bool has_text_ = false;
};

}  // namespace

bool RegisterTextDrop(HWND window,
                      std::function<void(const std::string&)> on_text) {
  if (FAILED(::OleInitialize(nullptr))) return false;
  auto* target = new TextDrop(std::move(on_text));
  const HRESULT result = ::RegisterDragDrop(window, target);
  // Windows memegang referensinya sendiri sampai RevokeDragDrop.
  target->Release();
  return SUCCEEDED(result);
}

void RevokeTextDrop(HWND window) { ::RevokeDragDrop(window); }
