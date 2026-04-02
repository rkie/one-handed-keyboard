//  KeyboardCapture.swift
//
//  A zero-size invisible UITextField that stays first responder,
//  intercepts all keystrokes before they reach the field, and
//  fires onKey for each one. A single sentinel space is maintained
//  so backspace is always detectable.

import SwiftUI
import UIKit

struct KeyboardCapture: UIViewRepresentable {
    @Binding var isActive: Bool
    var onKey: (String, [String]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onKey: onKey, isActive: $isActive)
    }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        field.autocorrectionType = .no
        field.autocapitalizationType = .none
        field.spellCheckingType = .no
        field.smartDashesType = .no
        field.smartQuotesType = .no
        field.returnKeyType = .default
        field.textColor = .clear
        field.tintColor = .clear      // hides cursor
        field.backgroundColor = .clear
        field.text = " "              // sentinel so backspace is always detectable
        return field
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        context.coordinator.onKey = onKey
        if isActive, !uiView.isFirstResponder {
            uiView.becomeFirstResponder()
        } else if !isActive, uiView.isFirstResponder {
            uiView.resignFirstResponder()
        }
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, UITextFieldDelegate {
        var onKey: (String, [String]) -> Void
        @Binding var isActive: Bool

        init(onKey: @escaping (String, [String]) -> Void, isActive: Binding<Bool>) {
            self.onKey = onKey
            self._isActive = isActive
        }

        func textField(
            _ textField: UITextField,
            shouldChangeCharactersIn range: NSRange,
            replacementString string: String
        ) -> Bool {
            if string.isEmpty {
                onKey("backspace", [])
            } else {
                for char in string {
                    onKey(char == "\n" ? "return" : String(char), [])
                }
            }
            // Reset sentinel after the event is processed
            DispatchQueue.main.async { textField.text = " " }
            return false
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            onKey("return", [])
            return false
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            isActive = false
        }
    }
}
