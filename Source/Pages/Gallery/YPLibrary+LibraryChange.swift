//
//  YPLibrary+LibraryChange.swift
//  YPImagePicker
//
//  Created by Sacha DSO on 26/01/2018.
//  Copyright © 2018 Yummypets. All rights reserved.
//

import UIKit
import Photos

extension YPLibraryVC: PHPhotoLibraryChangeObserver {
    func registerForLibraryChanges() {
        PHPhotoLibrary.shared().register(self)
    }

    public func photoLibraryDidChange(_ changeInstance: PHChange) {
        guard let fetchResult = self.mediaManager.fetchResult,
              let collectionChanges = changeInstance.changeDetails(for: fetchResult) else {
            ypLog("Some problems there.")
            return
        }

        DispatchQueue.main.async {
            self.mediaManager.fetchResult = collectionChanges.fetchResultAfterChanges
            self.v.collectionView.applyLibraryChange(YPLibraryChange(collectionChanges))
            self.updateAssetSelection()
            self.mediaManager.resetCachedAssets()
        }
    }

    fileprivate func updateAssetSelection() {
        // If no items selected in assetView, but there are already photos
        // after photoLibraryDidChange, than select first item in library.
        // It can be when user add photos from limited permission.
        if self.mediaManager.hasResultItems,
           selectedItems.isEmpty,
           let newAsset = self.mediaManager.getAsset(at: 0) {
            self.changeAsset(newAsset)
        }

        // If user decided to forbid all photos with limited permission
        // while using the lib we need to remove asset from assets view.
        if selectedItems.isEmpty == false,
           self.mediaManager.hasResultItems == false {
            self.v.assetZoomableView.clearAsset()
            self.selectedItems.removeAll()
            self.delegate?.libraryViewFinishedLoading()
        }
    }
}

/// The parts of a `PHFetchResultChangeDetails` the collection view update needs.
struct YPLibraryChange {
    var countBefore: Int
    var hasIncrementalChanges: Bool
    var hasMoves: Bool
    var removedIndexes: IndexSet?
    var insertedIndexes: IndexSet?
    var changedIndexes: IndexSet?
}

extension YPLibraryChange {
    init(_ details: PHFetchResultChangeDetails<PHAsset>) {
        self.init(countBefore: details.fetchResultBeforeChanges.count,
                  hasIncrementalChanges: details.hasIncrementalChanges,
                  hasMoves: details.hasMoves,
                  removedIndexes: details.removedIndexes,
                  insertedIndexes: details.insertedIndexes,
                  changedIndexes: details.changedIndexes)
    }
}

extension UICollectionView {
    /// Call after the data source already returns the items after the change.
    func applyLibraryChange(_ change: YPLibraryChange) {
        // Batch updates throw when the change starts from another count than the one shown,
        // e.g. when the fetch result was replaced without reloading the collection view.
        if !change.hasIncrementalChanges || change.hasMoves
            || numberOfItems(inSection: 0) != change.countBefore {
            reloadData()
        } else {
            performBatchUpdates({
                if let removedIndexes = change.removedIndexes,
                   removedIndexes.count != 0 {
                    self.deleteItems(at: removedIndexes.aapl_indexPathsFromIndexesWithSection(0))
                }

                if let insertedIndexes = change.insertedIndexes, insertedIndexes.count != 0 {
                    self.insertItems(at: insertedIndexes.aapl_indexPathsFromIndexesWithSection(0))
                }
            }, completion: { finished in
                guard finished,
                      let changedIndexes = change.changedIndexes,
                      changedIndexes.count != 0 else {
                    ypLog("Some problems there.")
                    return
                }

                self.reloadItems(at: changedIndexes.aapl_indexPathsFromIndexesWithSection(0))
            })
        }
    }
}
