function ListSliceSel = select_SliceOf_v2(dOFFvsON)

    % find best id_shift based on all nSection's matching
    nEncoder = size(dOFFvsON,3);
    nShift = size(dOFFvsON,4);
    for id_cut = 1:size(dOFFvsON,5)
        for id_encoder = 1:nEncoder
            for id_shift = 1:nShift
                rawdata(:,id_shift,id_encoder) = reshape(dOFFvsON(:,:,id_encoder,id_shift,id_cut),[],1);%nSectionxnSectionを一列に。
            end
            temp = rawdata(:,:,id_encoder);%さらにid_shiftシリーズでまとめる。２次元目はid_shift 1次元目は一列にしたnSecxnSec
            rawdata_series = temp(:);%それをさらに一列に
            [~, order] = sort(rawdata_series,'descend');%それぞれが何番目に大きいか。
            order_mat = reshape(order,[size(temp,1),size(temp,2)]);%もと行列に戻す。
            list_order_sum = sum(order_mat,1);%id_shift列ごとの順位を足す。
            ListSliceSel(id_encoder,id_cut) = min(find(list_order_sum == min(list_order_sum)));%順位の合計が一番少ないid_shiftを選ぶ
        end
    end

end