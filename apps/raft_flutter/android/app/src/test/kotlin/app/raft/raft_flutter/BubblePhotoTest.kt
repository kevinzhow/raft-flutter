package app.raft.raft_flutter

import org.junit.Assert.assertEquals
import org.junit.Test

class BubblePhotoTest {
    @Test
    fun aPhotoIsReadNoLargerThanTheBubbleNeeds() {
        assertEquals(1, photoSample(216, 216))
        assertEquals(1, photoSample(431, 900))
        assertEquals(2, photoSample(432, 900))
        assertEquals(8, photoSample(4032, 3024))
        // Bounds that could not be read.
        assertEquals(1, photoSample(-1, -1))
    }
}
