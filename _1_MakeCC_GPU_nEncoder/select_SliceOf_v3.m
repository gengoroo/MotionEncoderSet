function ListSliceSel = select_SliceOf_v3(dOFFvsON)

    % find best id_shift based on all nSection's matching
    nEncoder = size(dOFFvsON,3);%dOFFvsON(nSection,nSection,id_encorder,id_shift,id_cut)
    nSideCell = sqrt(nEncoder);
    nShift = size(dOFFvsON,4);
    for id_cut = 1:size(dOFFvsON,5)
        for id_encoder = 1:nEncoder
            for id_shift = 1:nShift
                rawdata(:,id_shift,id_encoder) = reshape(dOFFvsON(:,:,id_encoder,id_shift,id_cut),[],1);%nSectionxnSectionを一列に。
            end
            temp = rawdata(:,:,id_encoder);%さらにid_shiftシリーズでまとめる。２次元目はid_shift 1次元目は一列にしたnSecxnSec
            [~,idx] = sort(temp(:));
            rank = zeros(size(temp));
            rank(idx) = 1:numel(temp);
            list_order_sum = sum(rank,1);%id_shift列ごとの順位を足す。

            [id_tate_unit, id_yoko_unit] = ind2sub([nSideCell, nSideCell], id_encoder);
            ListSliceSel(id_tate_unit,id_yoko_unit,id_cut) = min(find(list_order_sum == min(list_order_sum)));%順位の合計が一番少ないid_shiftを選ぶ
        end
    end

end