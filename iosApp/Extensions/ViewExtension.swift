//
//  ViewExtension.swift
//  iosApp
//
//  Created by Brennan Reinhard on 6/25/25.
//

import SwiftUI
import Shared

extension View {
    // deprecated, async calls should always be propogated for cancellation and overall code semantics
    func performApiCall<T>(
        _ apiCall: @escaping () async throws -> OperationResult<T>,
        onSuccess: @escaping (T) -> Void,
        onError: @escaping (String, String?) -> Void
    ) {
        Task {
            do {
                let result = try await apiCall()
                handleApiResult(result,
                                onSuccess: onSuccess,
                                onError: { err in
                                    onError(err.error.error, err.error.message)
                                })
            } catch {
                onError("Unexpected Error", "Please try again later.")
            }
        }
    }
    
    func handleApiResult<T>(
        _ result: OperationResult<T>,
        onSuccess: (T) -> Void,
        onError: (OperationResultError) -> Void
    ) {
        switch onEnum(of: result) {
        case .success(let response):
            onSuccess(response.data!)
        case .error(let error):
            onError(error)
        }
    }


}
