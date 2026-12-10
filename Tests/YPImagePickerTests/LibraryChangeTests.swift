import UIKit
import XCTest
@testable import YPImagePicker

private final class CountingDataSource: NSObject, UICollectionViewDataSource {
    var count: Int

    init(count: Int) {
        self.count = count
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        collectionView.dequeueReusableCell(withReuseIdentifier: "cell", for: indexPath)
    }
}

final class LibraryChangeTests: XCTestCase {
    private var window: UIWindow!
    private var dataSource: CountingDataSource!
    private var collectionView: UICollectionView!

    override func setUp() {
        super.setUp()
        dataSource = CountingDataSource(count: 10)
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: 10, height: 10)
        collectionView = UICollectionView(frame: CGRect(x: 0, y: 0, width: 100, height: 100),
                                          collectionViewLayout: layout)
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "cell")
        collectionView.dataSource = dataSource
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        window.addSubview(collectionView)
        window.isHidden = false
        collectionView.layoutIfNeeded()
        XCTAssertEqual(collectionView.numberOfItems(inSection: 0), 10)
    }

    override func tearDown() {
        window.isHidden = true
        window = nil
        collectionView = nil
        dataSource = nil
        super.tearDown()
    }

    /// Crashlytics e635691aa43611e6a9292f1cf0d96ecb: the change was computed against a fetch result
    /// one item shorter than the one the collection view still showed, so the batch had no updates
    /// but the count dropped ("before = [269006], after = [269005], Updates = []").
    func testChangeFromCountTheCollectionViewDoesNotShowReloads() {
        dataSource.count = 9

        collectionView.applyLibraryChange(YPLibraryChange(countBefore: 9,
                                                          hasIncrementalChanges: true,
                                                          hasMoves: false,
                                                          removedIndexes: IndexSet(),
                                                          insertedIndexes: IndexSet(),
                                                          changedIndexes: IndexSet(integer: 0)))

        XCTAssertEqual(collectionView.numberOfItems(inSection: 0), 9)
    }

    func testRemovalFromShownCountUpdatesInPlace() {
        dataSource.count = 9

        collectionView.applyLibraryChange(YPLibraryChange(countBefore: 10,
                                                          hasIncrementalChanges: true,
                                                          hasMoves: false,
                                                          removedIndexes: IndexSet(integer: 3),
                                                          insertedIndexes: nil,
                                                          changedIndexes: nil))

        XCTAssertEqual(collectionView.numberOfItems(inSection: 0), 9)
    }
}
