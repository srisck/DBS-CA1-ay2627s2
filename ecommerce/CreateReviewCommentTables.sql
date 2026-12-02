-- ============================================
-- CA1: Review and Comment tables
-- Run on the "ecommerce" database AFTER the original 5 tables exist.
-- Re-running this file drops and recreates both tables (all reviews/comments are lost).
-- ============================================

DROP TABLE IF EXISTS public.comment CASCADE;
DROP TABLE IF EXISTS public.review CASCADE;

-- ============================================
-- REVIEW
-- One review per member per product. A member who bought the same product
-- in several orders still has a single review for it, which they can update.
-- The "must have a COMPLETED order for this product" rule involves other
-- tables, so it is enforced in create_review, not here.
-- ============================================
CREATE TABLE public.review (
    id SERIAL PRIMARY KEY,
    member_id INTEGER NOT NULL,
    product_id INTEGER NOT NULL,
    rating INTEGER NOT NULL,
    review_text VARCHAR(1000) NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_review_member FOREIGN KEY (member_id) REFERENCES public.member(id),
    CONSTRAINT fk_review_product FOREIGN KEY (product_id) REFERENCES public.product(id),
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT chk_review_text_not_blank CHECK (LENGTH(TRIM(review_text)) > 0),
    CONSTRAINT uq_review_member_product UNIQUE (member_id, product_id)
);

-- ============================================
-- COMMENT
-- parent_comment_id NULL      -> top-level comment on the review
-- parent_comment_id NOT NULL  -> reply to another comment (any depth)
-- Deleting a review deletes all its comments (ON DELETE CASCADE).
-- Deleting a comment is a soft delete (is_deleted = TRUE) so replies written
-- by other members are kept. The "review author cannot post a top-level
-- comment" rule is enforced in create_comment, not here.
-- ============================================
CREATE TABLE public.comment (
    id SERIAL PRIMARY KEY,
    review_id INTEGER NOT NULL,
    member_id INTEGER NOT NULL,
    parent_comment_id INTEGER,
    comment_text VARCHAR(500) NOT NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_comment_review FOREIGN KEY (review_id)
        REFERENCES public.review(id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_member FOREIGN KEY (member_id)
        REFERENCES public.member(id),
    -- Needed so the parent FK below can reference (id, review_id)
    CONSTRAINT uq_comment_id_review UNIQUE (id, review_id),
    -- A reply must belong to the same review as the comment it replies to
    CONSTRAINT fk_comment_parent FOREIGN KEY (parent_comment_id, review_id)
        REFERENCES public.comment(id, review_id) ON DELETE CASCADE,
    CONSTRAINT chk_comment_text_not_blank CHECK (LENGTH(TRIM(comment_text)) > 0)
);

-- ============================================
-- INDEXES for the lookups the app does most often
-- ============================================
CREATE INDEX idx_review_product_id ON public.review(product_id);          -- reviews on a product page
CREATE INDEX idx_comment_review_id ON public.comment(review_id);          -- comments under a review
CREATE INDEX idx_comment_parent_id ON public.comment(parent_comment_id);  -- replies under a comment
