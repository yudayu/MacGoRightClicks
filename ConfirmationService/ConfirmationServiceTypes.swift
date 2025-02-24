//
//  ConfirmationServiceTypes.swift
//  ConfirmationService
//
//  Created by Yu Dayu on 2025/2/24.
//

// A sample codable type that contains two numbers to be added together.
struct CalculationRequest: Codable {
    let firstNumber: Int
    let secondNumber: Int
}

// A sample codable type that contains the result of a calculation.
struct CalculationResponse: Codable {
    let result: Int
}
